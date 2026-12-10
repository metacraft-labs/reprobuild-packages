## `websocat` from source.
##
## websocat (vi/websocat) is netcat for WebSockets: it connects, listens and
## relays between WebSocket, TCP, Unix-socket, stdio and process endpoints.
## The crate and the command are both `websocat`.
##
## ## What the version pins
##
## 1.14.2, upstream's latest stable release, the version the interface's
## release binary carries. Upstream's 4.0 line (a rewrite) is still tagged
## alpha. The crate is the `v1.14.2` tag's tree except its `Cargo.lock`,
## which records the package's own version as 1.14.2 where the tag's still
## says 1.14.1, so the crate's lock is the one that builds `--locked`.
##
## ## Where the digest comes from
##
## `WebsocatCrateSha256` is the checksum crates.io's index publishes for
## `websocat` 1.14.2 (its `cksum` field). The crate downloaded from
## static.crates.io on 2026-12-10 hashes to the same value.
##
## ## Features
##
## Upstream's default features, which include `ssl` (the `wss://` client and
## TLS listener, through `native-tls` and `openssl-sys`) and `compression`.
## `vendored_openssl`, which would compile `openssl-src` into the executable,
## stays off: OpenSSL is the catalog's.
##
## ## OpenSSL: the catalog's, linked statically
##
## `openssl-sys` is pointed at the sibling `packages/source/openssl`
## install through `OPENSSL_DIR` (and `OPENSSL_NO_VENDOR`), so a host
## OpenSSL with headers installed cannot stand in for it. It is linked
## statically (`OPENSSL_STATIC`): nothing gives an executable built by
## cargo here a library search path at run time, and the catalog's OpenSSL
## is newer than the 3.0 many hosts carry, so a dynamic link would bind to
## whichever `libssl.so.3` the host happens to have. Linked statically, the
## executable needs only the C library, as upstream's own static release
## binaries do.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/we/websocat/package.nix`) builds the same default
## features against its OpenSSL, through pkg-config with
## `OPENSSL_NO_VENDOR`, and links it dynamically, which its store paths make
## safe. It also wraps the executable to put bash on `PATH` for the `sh-c:`
## endpoint; this recipe installs the bare executable, which runs `sh` from
## the host's `PATH`. Spack has no websocat package.
##
## ## The dependency closure
##
## The 222 crates of the `Cargo.lock` the crate ships, all from crates.io,
## pinned in `cargo-vendor.manifest` beside this file
## (`nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`). The build is
## `--locked --offline`.
##
## ## Verification
##
## Built in the cloud sandbox (V2): `repro build` in path mode on Linux
## x86_64, with Rust 1.97.0 and gcc 15.2 from the build host, the catalog's
## OpenSSL built by its own recipe (`openssl` and `zlib` realized from
## source), the 222 crates vendored from the manifest beside this file and
## `cargo build --locked --offline`. The resulting binary reports
## `websocat 1.14.2`, carries OpenSSL statically and needs only libc and
## libgcc_s at run time.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  WebsocatVersion* = "1.14.2"
  WebsocatCrateUrl* =
    "https://static.crates.io/crates/websocat/websocat-" & WebsocatVersion &
    ".crate"
  WebsocatCrateSha256* =
    "535bb13af2626dc5d361155e7e3a0dfe8dda4ef70a838626ba2528d1add177d6"

proc websocatBuildEnv*(): seq[(string, string)] =
  ## Where `openssl-sys` finds the catalog's OpenSSL, and how it links it.
  @[
    ("OPENSSL_NO_VENDOR", "1"),
    ("OPENSSL_DIR", sourcePackageInstallPath("openssl", "usr")),
    ("OPENSSL_STATIC", "1"),
  ]

package websocatSource:
  versions:
    "1.14.2":
      sourceRevision = "v" & WebsocatVersion
      sourceUrl = WebsocatCrateUrl
      sourceRepository = "https://github.com/vi/websocat.git"

  fetch:
    url: WebsocatCrateUrl
    sha256: WebsocatCrateSha256
    # A `.crate` wraps its tree in one `<crate>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain. Every crate of the closure declares a
    # rust-version of 1.80 or less, so the catalog's default release builds
    # it.
    "cargo >=1.94"
    "rustc >=1.94"
    # `openssl-sys` compiles a small C probe through the `cc` crate, and
    # rustc links through `cc`.
    "gcc >=11"
    # The vendor step unpacks the `.crate` gzip tarballs (tar execs gzip).
    "tar"
    "gzip"

  buildDeps:
    # What the executable LINKS: OpenSSL, the sibling recipe.
    "openssl >=3.0"

  config:
    discard

  executable websocat:
    discard

  build:
    setCurrentOwningPackageOverride("websocatSource")
    try:
      let pkg = cargo_package(extraEnv = websocatBuildEnv())
      discard pkg.executable("websocat")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
