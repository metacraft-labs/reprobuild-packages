## The `ncspot` from-source recipe.
##
## Pins the crate and its digest, the nixpkgs-shaped options and the
## libraries they link, the stamps that must not come from the enclosing
## checkout or the clock, and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/ncspot/repro as ncspotInterface

proc depNames(deps: seq[string]): seq[string] =
  for dep in deps:
    result.add(dep.splitWhitespace()[0])

suite "ncspot source recipe":
  test "fetches the ncspot 1.5.1 crate at the crates.io digest":
    let spec = registeredFetchSpec("ncspotSource")
    check spec.url ==
      "https://static.crates.io/crates/ncspot/ncspot-1.5.1.crate"
    check spec.hashHex == NcspotCrateSha256
    check spec.hashHex ==
      "395ecb72ae32659e77d5957a461e516d87b988079912e9a38463bf5f65e274fa"
    check spec.extractStrip == 1

  test "publishes the ncspot command":
    let artifacts = registeredArtifacts("ncspotSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "ncspot"
    check artifacts[0].kind == dakExecutable

  test "declares the toolchain the closure needs":
    let deps = registeredNativeBuildDeps("ncspotSource")
    check "cargo >=1.89" in deps
    check "rustc >=1.89" in deps
    check deps.anyIt(it.startsWith("gcc"))
    check "pkg-config" in deps
    # aws-lc-sys uses its `cc` builder; nothing runs cmake or nasm.
    for absent in ["cmake", "nasm", "pkgconf", "python3"]:
      check not deps.anyIt(it.startsWith(absent))

  test "the defaults are nixpkgs' Linux defaults without PulseAudio":
    check ncspotFeatures(NcspotDefaults) == @["alsa_backend",
      "share_clipboard", "crossterm_backend", "mpris", "notify"]
    check not NcspotDefaults.withPulseAudio
    check not NcspotDefaults.withCover
    check not NcspotDefaults.withNcurses
    check not NcspotDefaults.withPortAudio

  test "buildDeps are exactly the libraries the defaults link":
    let declared = depNames(registeredBuildDeps("ncspotSource"))
    let linked = ncspotLibraries(NcspotDefaults)
    check declared.len == linked.len
    for library in linked:
      check library in declared
    # MPRIS and notifications speak D-Bus through zbus: nothing links
    # libdbus-1, and no curses library is reached by the crossterm UI.
    check "dbus" notin declared
    check "ncurses" notin declared
    check "pulseaudio" notin declared

  test "every option maps to its upstream feature and library":
    let all = NcspotOptions(withALSA: true, withClipboard: true,
      withCover: true, withCrossterm: true, withMPRIS: true,
      withNcurses: true, withNotify: true, withPancurses: true,
      withPortAudio: true, withPulseAudio: true, withRodio: true,
      withShareSelection: true, withTermion: true)
    check ncspotFeatures(all).len == 13
    check ncspotLibraries(all) ==
      @["openssl", "alsa-lib", "pulseaudio", "ncurses", "portaudio"]
    check ncspotFeatures(NcspotOptions()).len == 0
    # OpenSSL stays: native-tls is the TLS of librespot and rspotify.
    check ncspotLibraries(NcspotOptions()) == @["openssl"]
    check ncspotLibraries(NcspotOptions(withRodio: true)) ==
      @["openssl", "alsa-lib"]

  test "the stamps never come from the enclosing checkout or the clock":
    let env = ncspotEnv("/p/usr", @["/a/pkgconfig", "/b/pkgconfig"])
    check ("OPENSSL_DIR", "/p/usr") in env
    check ("OPENSSL_NO_VENDOR", "1") in env
    check ("GIT_DIR", "/dev/null") in env
    check ("SOURCE_DATE_EPOCH", "0") in env
    check ("PKG_CONFIG_PATH", "/a/pkgconfig:/b/pkgconfig") in env
    check not ncspotEnv("/p/usr", @[]).anyIt(it[0] == "PKG_CONFIG_PATH")

suite "ncspot vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the generated one":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 590

  test "every entry is a crates.io archive with a digest":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version
      check entry.name != "ncspot"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the C-bearing crates are the documented ones":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for present in ["alsa-sys", "openssl-sys", "aws-lc-sys", "ring", "zbus"]:
      check present in names
    # zbus, not libdbus: nothing in the closure can link libdbus-1.
    check "libdbus-sys" notin names

suite "ncspot interface":
  test "the release archive is the version and the command this recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "ncspot")
    check hits.len == 1
    if hits.len == 1:
      let slices = hits[0].tarballProvisioning
      # Linux x86_64 only, the one platform pinned.
      check slices.len == 1
      if slices.len == 1:
        check slices[0].os == "linux"
        check slices[0].cpu == "x86_64"
        check slices[0].archiveType == "tar.gz"
        check slices[0].executablePath == "ncspot"
        check slices[0].detail.version == NcspotVersion
        check slices[0].sha256.len == 64
        check ("/v" & NcspotVersion & "/") in slices[0].url
    let artifacts = registeredArtifacts("ncspotSource")
    check artifacts.len == 1
    if artifacts.len == 1:
      check artifacts[0].artifactName == "ncspot"
