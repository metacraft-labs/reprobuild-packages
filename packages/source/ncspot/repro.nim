## `ncspot` from source: a terminal Spotify client.
##
## ncspot plays Spotify through librespot inside a terminal, with an
## ncmpc-like interface. The catalog's `spotify` is the vendor's own
## desktop client; this is a separate program, and it needs a Spotify
## Premium account to play. The package this recipe realizes is `ncspot`,
## `packages/interfaces/ncspot`; crates.io publishes the crate under the
## same name.
##
## ## What the version pins
##
## 1.5.1, the newest release (upstream tag `v1.5.1`), the version nixpkgs
## carries and the one the interface's release archive carries.
##
## Digest: `NcspotCrateSha256` is the `cksum` the crates.io index publishes
## for `ncspot` 1.5.1, and equals the SHA-256 of the crate downloaded on
## 2026-12-10. Every entry of `cargo-vendor.manifest` was compared with the
## index's `cksum` for that crate version the same day.
##
## Built in the cloud sandbox (V2): `repro build packages/source/ncspot
## --tool-provisioning=path --tool-provisioning-for=openssl=from-source
## --tool-provisioning-for=alsa-lib=from-source --daemon=off` on Linux
## x86_64, after building `packages/source/openssl` (with zlib from source)
## and `packages/source/alsa-lib`, with rustc and cargo 1.97.0 and gcc 15.2
## from PATH. The executable records no path to those two libraries, so the
## smoke run put their installed library directories on `LD_LIBRARY_PATH`,
## and `ncspot --version` printed `ncspot 1.5.1`.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` pins all 590 crates of the `Cargo.lock` the crate
## ships, generated with
## `nim r tools/cargo_vendor_manifest.nim <crate>/Cargo.lock`. The highest
## `rust-version` among them is 1.89 (`zbus` 6, `notify-rust` 4.18).
##
## What the default options link, and from where:
##
## * ALSA (`alsa-sys`, the librespot ALSA backend): the catalog's
##   `alsa-lib`, found through its `alsa.pc`.
## * OpenSSL (`openssl-sys`, through `native-tls`, which librespot and
##   rspotify use on Linux): the catalog's `openssl`, named by
##   `OPENSSL_DIR`, as `packages/source/vaultwarden` does.
## * AWS-LC (`aws-lc-sys`, the crypto provider of `reqwest`'s default
##   rustls): compiled from the vendored crate with its `cc` builder and
##   linked statically, so it needs the C compiler and no cmake. nixpkgs
##   adds a prebuilt `aws-lc` instead; the catalog has none.
## * `ring` compiles C and assembly through the `cc` crate.
##
## D-Bus is spoken, not linked: MPRIS and notifications go through `zbus`,
## a pure-Rust implementation of the protocol, so no `libdbus-1` is built or
## linked (the lock file has no `libdbus-sys`). nixpkgs still lists `dbus`,
## `libxcb`, `ncurses` and `python3`; in 1.5.1 the clipboard is `arboard`
## over the pure-Rust `x11rb` and `wl-clipboard-rs`, and `ncurses` is
## reached only by the curses backends, so none of them is declared for the
## defaults.
##
## ## The version stamp and the build ID
##
## `build.rs` appends `git rev-parse --short HEAD` to the version, and
## librespot-core's runs `git` through `vergen-gitcl`. The crate carries no
## `.git`, and the directory above the build is this catalog's own checkout,
## so both would describe this repository. `GIT_DIR=/dev/null` makes every
## git call fail, as it would on a release tarball, so `ncspot --version`
## prints the crate version alone. librespot-core also stamps the build date
## and a build ID that is random unless `SOURCE_DATE_EPOCH` is set; the
## recipe sets it to 0, as `packages/source/openssl` does.
##
## ## Options, after nixpkgs
##
## `NcspotOptions` mirrors the `with*` arguments of nixpkgs'
## `pkgs/by-name/nc/ncspot/package.nix` (Spack has no ncspot), and like
## nixpkgs the build turns the crate's default features off and enables
## exactly what the options select. `NcspotDefaults` keeps nixpkgs' Linux
## defaults with one exception: `withPulseAudio` is off. The ALSA backend
## reaches a PulseAudio or PipeWire server through the server's ALSA plugin,
## and leaving it off keeps libpulse, and the catalog's pulseaudio build,
## out of the closure. `ncspotLibraries` names the catalog libraries a set
## of options links; `buildDeps:` follows it for the defaults. The catalog
## has no PortAudio, so `withPortAudio` (nixpkgs' macOS default) cannot be
## built here yet.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  NcspotVersion* = "1.5.1"
  NcspotCrateUrl* =
    "https://static.crates.io/crates/ncspot/ncspot-" & NcspotVersion & ".crate"
  NcspotCrateSha256* =
    "395ecb72ae32659e77d5957a461e516d87b988079912e9a38463bf5f65e274fa"

type
  NcspotOptions* = object
    ## The build's feature switches, named after nixpkgs' arguments.
    withALSA*: bool            ## `alsa_backend`; links alsa-lib
    withClipboard*: bool       ## `share_clipboard`
    withCover*: bool           ## `cover`: album art in the terminal
    withCrossterm*: bool       ## `crossterm_backend`: the terminal UI
    withMPRIS*: bool           ## `mpris`, over zbus
    withNcurses*: bool         ## `ncurses_backend`; links ncurses
    withNotify*: bool          ## `notify`: desktop notifications, over zbus
    withPancurses*: bool       ## `pancurses_backend`; links ncurses
    withPortAudio*: bool       ## `portaudio_backend`; links PortAudio
    withPulseAudio*: bool      ## `pulseaudio_backend`; links libpulse
    withRodio*: bool           ## `rodio_backend`; links alsa-lib via cpal
    withShareSelection*: bool  ## `share_selection`
    withTermion*: bool         ## `termion_backend`

const NcspotDefaults* = NcspotOptions(
  withALSA: true,
  withClipboard: true,
  withCover: false,
  withCrossterm: true,
  withMPRIS: true,
  withNcurses: false,
  withNotify: true,
  withPancurses: false,
  withPortAudio: false,
  withPulseAudio: false,
  withRodio: false,
  withShareSelection: false,
  withTermion: false)
  ## nixpkgs' Linux defaults, except `withPulseAudio` (see the header).

proc ncspotFeatures*(options: NcspotOptions): seq[string] =
  ## The Cargo features `options` selects, in nixpkgs' order. The crate's
  ## own defaults are off, so this list is the whole feature set.
  if options.withALSA: result.add("alsa_backend")
  if options.withClipboard: result.add("share_clipboard")
  if options.withCover: result.add("cover")
  if options.withCrossterm: result.add("crossterm_backend")
  if options.withMPRIS: result.add("mpris")
  if options.withNcurses: result.add("ncurses_backend")
  if options.withNotify: result.add("notify")
  if options.withPancurses: result.add("pancurses_backend")
  if options.withPortAudio: result.add("portaudio_backend")
  if options.withPulseAudio: result.add("pulseaudio_backend")
  if options.withRodio: result.add("rodio_backend")
  if options.withShareSelection: result.add("share_selection")
  if options.withTermion: result.add("termion_backend")

proc ncspotLibraries*(options: NcspotOptions): seq[string] =
  ## The catalog packages whose C libraries a build with `options` links.
  ## OpenSSL is linked whatever the options: `native-tls` is how librespot
  ## and rspotify reach TLS on Linux.
  result = @["openssl"]
  if options.withALSA or options.withRodio: result.add("alsa-lib")
  if options.withPulseAudio: result.add("pulseaudio")
  if options.withNcurses or options.withPancurses: result.add("ncurses")
  if options.withPortAudio: result.add("portaudio")

proc ncspotEnv*(opensslPrefix: string; pkgConfigDirs: seq[string]):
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

package ncspotSource:
  versions:
    "1.5.1":
      sourceRevision = "v" & NcspotVersion
      sourceUrl = NcspotCrateUrl
      sourceRepository = "https://github.com/hrkfdn/ncspot.git"

  fetch:
    url: NcspotCrateUrl
    sha256: NcspotCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.89"
    "rustc >=1.89"
    # rustc links through `cc` from PATH (decision 35); `aws-lc-sys` and
    # `ring` compile C and assembly through the `cc` crate.
    "gcc >=11"
    # `alsa-sys` asks pkg-config for `alsa`.
    "pkg-config"

  buildDeps:
    # What the executable LINKS with `NcspotDefaults`; `ncspotLibraries`
    # is the same list, and the test holds the two together.
    "openssl >=3.0"
    "alsa-lib >=1.2"

  config:
    discard

  executable ncspot:
    discard

  build:
    setCurrentOwningPackageOverride("ncspotSource")
    try:
      let libraries = ncspotLibraries(NcspotDefaults)
      let pkg = cargo_package(
        features = ncspotFeatures(NcspotDefaults),
        noDefaultFeatures = true,
        extraEnv = ncspotEnv(sourcePackageInstallPath("openssl", "usr"),
          pkgConfigDirsOf(libraries)))
      discard pkg.executable("ncspot")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
