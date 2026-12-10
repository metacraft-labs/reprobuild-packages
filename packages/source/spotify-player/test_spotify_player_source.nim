## The `spotify-player` from-source recipe.
##
## Pins the crate and its digest, the nixpkgs-shaped options and the
## libraries they link, the stamps that must not come from the enclosing
## checkout or the clock, and the vendored closure. The crate, the command
## and the package carry three spellings (`spotify_player`,
## `spotify_player`, `spotify-player`); the first case pins them so a
## rename on either side cannot pass silently.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/spotify-player/repro" as spotifyPlayerInterface

proc depNames(deps: seq[string]): seq[string] =
  for dep in deps:
    result.add(dep.splitWhitespace()[0])

suite "spotify-player source recipe":
  test "fetches the spotify_player crate and publishes its command":
    let spec = registeredFetchSpec("spotifyPlayerSource")
    check spec.url == "https://static.crates.io/crates/spotify_player/" &
      "spotify_player-0.25.2.crate"
    check spec.hashHex == SpotifyPlayerCrateSha256
    check spec.hashHex ==
      "af9db1e47c9d79f2d6ca5bcf747eeeda2070bb1d65c9f294d5d38dd178652144"
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("spotifyPlayerSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "spotify_player"
    check artifacts[0].kind == dakExecutable

  test "declares the toolchain the closure needs":
    # `kstring` 2.0.4 declares rust-version 1.96.
    let deps = registeredNativeBuildDeps("spotifyPlayerSource")
    check "cargo >=1.96" in deps
    check "rustc >=1.96" in deps
    check deps.anyIt(it.startsWith("gcc"))
    check "pkg-config" in deps
    for absent in ["cmake", "clang", "nasm", "pkgconf"]:
      check not deps.anyIt(it.startsWith(absent))

  test "the defaults are nixpkgs'":
    check spotifyPlayerFeatures(SpotifyPlayerDefaults) == @["rodio-backend",
      "media-control", "image", "daemon", "notify", "streaming", "sixel",
      "fzf"]
    check SpotifyPlayerDefaults.withAudioBackend == sabRodio

  test "buildDeps are exactly the libraries the defaults link":
    let declared = depNames(registeredBuildDeps("spotifyPlayerSource"))
    let linked = spotifyPlayerLibraries(SpotifyPlayerDefaults)
    check linked == @["openssl", "alsa-lib", "dbus"]
    check declared.len == linked.len
    for library in linked:
      check library in declared
    # `sixel` is an alias of `image` in 0.25.2: no libsixel.
    check "libsixel" notin declared

  test "every backend maps to its feature and library":
    check backendName(sabNone) == ""
    check spotifyPlayerFeatures(SpotifyPlayerOptions()) == newSeq[string]()
    check spotifyPlayerLibraries(SpotifyPlayerOptions()) == @["openssl"]
    let pulse = SpotifyPlayerOptions(withAudioBackend: sabPulseAudio)
    check spotifyPlayerFeatures(pulse) == @["pulseaudio-backend"]
    check spotifyPlayerLibraries(pulse) == @["openssl", "pulseaudio"]
    let rodioJack = SpotifyPlayerOptions(withAudioBackend: sabRodioJack)
    check spotifyPlayerFeatures(rodioJack) == @["rodiojack-backend"]
    check spotifyPlayerLibraries(rodioJack) ==
      @["openssl", "alsa-lib", "jack2"]
    check spotifyPlayerLibraries(SpotifyPlayerOptions(withNotify: true)) ==
      @["openssl", "dbus"]
    for backend in SpotifyPlayerAudioBackend:
      if backend != sabNone:
        let features = spotifyPlayerFeatures(
          SpotifyPlayerOptions(withAudioBackend: backend))
        check features == @[backendName(backend) & "-backend"]

  test "the stamps never come from the enclosing checkout or the clock":
    let env = spotifyPlayerEnv("/p/usr", @["/a/pkgconfig"])
    check ("OPENSSL_DIR", "/p/usr") in env
    check ("OPENSSL_NO_VENDOR", "1") in env
    check ("GIT_DIR", "/dev/null") in env
    check ("SOURCE_DATE_EPOCH", "0") in env
    check ("PKG_CONFIG_PATH", "/a/pkgconfig") in env

suite "spotify-player vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the generated one":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 761

  test "every entry is a crates.io archive with a digest":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version
      check entry.name != "spotify_player"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the C-bearing crates are the documented ones":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for present in ["alsa-sys", "libdbus-sys", "openssl-sys", "ring"]:
      check present in names
    # No sixel binding: `sixel` is served by the pure-Rust ratatui-image.
    check "sixel-sys" notin names

suite "spotify-player interface":
  test "the release archive is the version and the command this recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "spotify-player")
    check hits.len == 1
    if hits.len == 1:
      let slices = hits[0].tarballProvisioning
      # Linux x86_64 only, the one platform pinned.
      check slices.len == 1
      if slices.len == 1:
        check slices[0].os == "linux"
        check slices[0].cpu == "x86_64"
        check slices[0].archiveType == "tar.gz"
        check slices[0].executablePath == "spotify_player"
        check slices[0].detail.version == SpotifyPlayerVersion
        check slices[0].sha256.len == 64
        check ("/v" & SpotifyPlayerVersion & "/") in slices[0].url
    let artifacts = registeredArtifacts("spotifyPlayerSource")
    check artifacts.len == 1
    if artifacts.len == 1:
      check artifacts[0].artifactName == "spotify_player"
