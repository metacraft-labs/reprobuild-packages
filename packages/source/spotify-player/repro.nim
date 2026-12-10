## `spotify-player` from source: a terminal Spotify client.
##
## spotify-player is a Spotify client for the terminal that aims at feature
## parity with the official one; with its `streaming` feature it plays
## through librespot itself and needs a Spotify Premium account. The
## package this recipe realizes is `spotify-player`,
## `packages/interfaces/spotify-player`; crates.io publishes the crate as
## `spotify_player`, which is also the name of the command.
##
## ## What the version pins
##
## 0.25.2, the newest release (upstream tag `v0.25.2`), the version nixpkgs
## carries and the one the interface's release archive carries.
##
## Digest: `SpotifyPlayerCrateSha256` is the `cksum` the crates.io index
## publishes for `spotify_player` 0.25.2, and equals the SHA-256 of the
## crate downloaded on 2026-12-10. Every entry of `cargo-vendor.manifest`
## was compared with the index's `cksum` for that crate version the same
## day.
##
## Not built.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` pins all 761 crates of the `Cargo.lock` the crate
## ships, generated with
## `nim r tools/cargo_vendor_manifest.nim <crate>/Cargo.lock`. The highest
## `rust-version` among them is 1.96 (`kstring` 2.0.4), so the catalog's
## Rust 1.94 release cannot build it and 1.97.1 can.
##
## What the default options link, and from where:
##
## * ALSA (`alsa-sys`, under `cpal`, which the rodio backend plays
##   through): the catalog's `alsa-lib`, found through its `alsa.pc`.
## * libdbus-1 (`libdbus-sys`, under the `dbus` crate that `souvlaki`'s
##   MPRIS media control and `notify-rust`'s `d` backend use): the catalog's
##   `dbus`, found through its `dbus-1.pc`.
## * OpenSSL (`openssl-sys`, through `native-tls`, which librespot and
##   rspotify's reqwest use on Linux): the catalog's `openssl`, named by
##   `OPENSSL_DIR`, as `packages/source/vaultwarden` does.
## * `ring` compiles C and assembly through the `cc` crate.
##
## nixpkgs also lists `cmake`, bindgen, `fontconfig` and, for `withSixel`,
## `libsixel`. In 0.25.2 the `sixel` feature is only an alias of `image`
## (the pure-Rust `ratatui-image` encodes sixel), and nothing the default
## options compile runs cmake or bindgen or links fontconfig, so none of
## them is declared. `winit` and the `windows` crates of the media-control
## feature are Windows and macOS dependencies.
##
## ## The build stamps
##
## librespot-core's `build.rs` runs `git` through `vergen-gitcl` and stamps
## the build date and a build ID that is random unless `SOURCE_DATE_EPOCH`
## is set. The crate carries no `.git` and the directory above the build is
## this catalog's own checkout, so `GIT_DIR=/dev/null` makes every git call
## fail, as on a release tarball, and `SOURCE_DATE_EPOCH` is 0, as
## `packages/source/openssl` sets it.
##
## ## Options, after nixpkgs
##
## `SpotifyPlayerOptions` mirrors the arguments of nixpkgs'
## `pkgs/by-name/sp/spotify-player/package.nix` (Spack has no
## spotify-player), with the same defaults: every feature on and the rodio
## audio backend. Like nixpkgs the build turns the crate's default features
## off and enables exactly what the options select; upstream's default
## `rustls-tls` (which, despite its name, selects reqwest's native-tls) is
## not needed, because rspotify already turns that on. `spotifyPlayerLibraries`
## names the libraries a set of options links; `buildDeps:` follows it for
## the defaults. PortAudio, JACK, SDL2 and GStreamer, the libraries of the
## other backends, are not in the catalog yet.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  SpotifyPlayerVersion* = "0.25.2"
  SpotifyPlayerCrateUrl* =
    "https://static.crates.io/crates/spotify_player/spotify_player-" &
    SpotifyPlayerVersion & ".crate"
  SpotifyPlayerCrateSha256* =
    "af9db1e47c9d79f2d6ca5bcf747eeeda2070bb1d65c9f294d5d38dd178652144"

type
  SpotifyPlayerAudioBackend* = enum
    ## nixpkgs' `withAudioBackend` values; `sabNone` is its `""`.
    sabNone, sabAlsa, sabPulseAudio, sabRodio, sabPortAudio, sabJackAudio,
    sabRodioJack, sabSdl, sabGstreamer

  SpotifyPlayerOptions* = object
    ## The build's feature switches, named after nixpkgs' arguments.
    withStreaming*: bool     ## `streaming`: play through librespot
    withDaemon*: bool        ## `daemon`: run without a terminal
    withAudioBackend*: SpotifyPlayerAudioBackend  ## `<backend>-backend`
    withMediaControl*: bool  ## `media-control`: MPRIS; links libdbus-1
    withImage*: bool         ## `image`: cover art in the terminal
    withNotify*: bool        ## `notify`: notifications; links libdbus-1
    withSixel*: bool         ## `sixel`: an alias of `image` in 0.25.2
    withFuzzy*: bool         ## `fzf`: fuzzy search

const SpotifyPlayerDefaults* = SpotifyPlayerOptions(
  withStreaming: true,
  withDaemon: true,
  withAudioBackend: sabRodio,
  withMediaControl: true,
  withImage: true,
  withNotify: true,
  withSixel: true,
  withFuzzy: true)
  ## nixpkgs' defaults.

proc backendName*(backend: SpotifyPlayerAudioBackend): string =
  ## The name nixpkgs and the crate's `<name>-backend` feature use.
  case backend
  of sabNone: ""
  of sabAlsa: "alsa"
  of sabPulseAudio: "pulseaudio"
  of sabRodio: "rodio"
  of sabPortAudio: "portaudio"
  of sabJackAudio: "jackaudio"
  of sabRodioJack: "rodiojack"
  of sabSdl: "sdl"
  of sabGstreamer: "gstreamer"

proc spotifyPlayerFeatures*(options: SpotifyPlayerOptions): seq[string] =
  ## The Cargo features `options` selects, in nixpkgs' order. The crate's
  ## own defaults are off, so this list is the whole feature set.
  if options.withAudioBackend != sabNone:
    result.add(backendName(options.withAudioBackend) & "-backend")
  if options.withMediaControl: result.add("media-control")
  if options.withImage: result.add("image")
  if options.withDaemon: result.add("daemon")
  if options.withNotify: result.add("notify")
  if options.withStreaming: result.add("streaming")
  if options.withSixel: result.add("sixel")
  if options.withFuzzy: result.add("fzf")

proc spotifyPlayerLibraries*(options: SpotifyPlayerOptions): seq[string] =
  ## The packages whose C libraries a Linux build with `options` links.
  ## OpenSSL is linked whatever the options: `native-tls` is how librespot
  ## and rspotify reach TLS on Linux. The last four are nixpkgs' names for
  ## libraries the catalog does not carry yet.
  result = @["openssl"]
  case options.withAudioBackend
  of sabAlsa, sabRodio: result.add("alsa-lib")
  of sabRodioJack: result.add(["alsa-lib", "jack2"])
  of sabPulseAudio: result.add("pulseaudio")
  of sabPortAudio: result.add("portaudio")
  of sabJackAudio: result.add("jack2")
  of sabSdl: result.add("sdl2")
  of sabGstreamer: result.add("gstreamer")
  of sabNone: discard
  if options.withMediaControl or options.withNotify: result.add("dbus")

proc spotifyPlayerEnv*(opensslPrefix: string; pkgConfigDirs: seq[string]):
    seq[(string, string)] =
  ## Where `openssl-sys` and the pkg-config-driven `-sys` crates find the
  ## catalog's libraries, and the stamps that must not depend on the
  ## checkout or the clock.
  result = @[
    ("OPENSSL_DIR", opensslPrefix),
    ("OPENSSL_NO_VENDOR", "1"),
    ("GIT_DIR", "/dev/null"),
    ("SOURCE_DATE_EPOCH", "0"),
  ]
  if pkgConfigDirs.len > 0:
    result.add(("PKG_CONFIG_PATH", pkgConfigDirs.join(":")))

proc pkgConfigDirsOf*(libraries: seq[string]): seq[string] =
  ## The install-mirror `pkgconfig` directories of `libraries`, OpenSSL
  ## excepted (`OPENSSL_DIR` names it).
  for library in libraries:
    if library != "openssl":
      result.add(sourcePackageInstallPath(library, "usr", "lib", "pkgconfig"))
      result.add(sourcePackageInstallPath(library, "usr", "share",
        "pkgconfig"))

package spotifyPlayerSource:
  versions:
    "0.25.2":
      sourceRevision = "v" & SpotifyPlayerVersion
      sourceUrl = SpotifyPlayerCrateUrl
      sourceRepository = "https://github.com/aome510/spotify-player.git"

  fetch:
    url: SpotifyPlayerCrateUrl
    sha256: SpotifyPlayerCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.96"
    "rustc >=1.96"
    # rustc links through `cc` from PATH (decision 35); `ring` compiles C
    # and assembly through the `cc` crate.
    "gcc >=11"
    # `alsa-sys` and `libdbus-sys` ask pkg-config for `alsa` and `dbus-1`.
    "pkg-config"

  buildDeps:
    # What the executable LINKS with `SpotifyPlayerDefaults`;
    # `spotifyPlayerLibraries` is the same list, and the test holds the two
    # together.
    "openssl >=3.0"
    "alsa-lib >=1.2"
    "dbus >=1.14"

  config:
    discard

  executable spotify_player:
    discard

  build:
    setCurrentOwningPackageOverride("spotifyPlayerSource")
    try:
      let libraries = spotifyPlayerLibraries(SpotifyPlayerDefaults)
      let pkg = cargo_package(
        features = spotifyPlayerFeatures(SpotifyPlayerDefaults),
        noDefaultFeatures = true,
        extraEnv = spotifyPlayerEnv(sourcePackageInstallPath("openssl", "usr"),
          pkgConfigDirsOf(libraries)))
      discard pkg.executable("spotify_player")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
