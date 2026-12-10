## `miniserve` from source: serve a directory (or single files) over HTTP
## from the command line, with uploads, archives and optional TLS.
##
## Built in the cloud sandbox (V2): `repro build packages/source/miniserve`
## (PATH tool profile, rustc 1.97) produced a `miniserve` reporting
## `miniserve 0.35.0` and linking no OpenSSL. A file it served was
## downloaded intact by this catalog's `aria2c` and `lftp`.
##
## ## Source
##
## miniserve 0.35.0, upstream's newest release, from its crates.io package.
## Its SHA-256 is the checksum crates.io publishes for the version, and the
## downloaded bytes match it. The `.crate` carries the release's
## `Cargo.lock` byte for byte, which is what `cargo-vendor.manifest` beside
## this file pins: 456 crates.io dependencies, each by the checksum the
## lockfile records.
##
## ## Features
##
## upstream's default feature set is `tls`: rustls with the `ring`
## provider, through actix-web. miniserve has no OpenSSL backend, so the
## default build already links no OpenSSL. Two dependencies compile C
## through the `cc` crate, `ring` and `zstd-sys` (bundled zstd, for
## actix-http's zstd content encoding), hence the C compiler.
##
## Prior art: nixpkgs (`pkgs/by-name/mi/miniserve`) builds the default
## features and lists `openssl` and `zstd` as build inputs, neither of
## which the dependency graph links (zstd-sys uses its bundled copy unless
## told to use pkg-config). Spack has no miniserve package.
##
## ## Symbolic links
##
## miniserve follows symbolic links by default, on every route, including
## links that point outside the served directory; `--no-symlinks` (`-P`)
## hides them. In 0.35.0 that flag is not applied to ZIP downloads
## (`--enable-zip`): the ZIP writer reads each entry's type through
## metadata that follows the link, so it never sees a link and packages the
## target. TAR downloads honour the flag. A tree served with
## `--no-symlinks` because it holds links to content outside it should
## therefore not also be served with `--enable-zip`. nixpkgs applies a
## local patch for this (from upstream pull request #1573, not merged
## upstream); this recipe builds the release as published.
##
## ## Configuration
##
## `tls` (on, upstream's default) builds the `tls` feature; off, the build
## passes `--no-default-features` and serves plain HTTP only, which is what
## upstream does for targets `ring` cannot build for.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MiniserveVersion* = "0.35.0"
  MiniserveCrateUrl* = "https://static.crates.io/crates/miniserve/" &
    "miniserve-" & MiniserveVersion & ".crate"
  MiniserveCrateSha256* =
    "f1b4d21e72ebf1a464a623a73e3be821bd29a52e5a99a235401b67f19b20702e"
  MiniserveTlsConfigKey* = "package.miniserveSource.tls"

proc miniserveTlsRequested*(): bool =
  ## Whether this build asks for the `tls` feature: the `tls`
  ## configurable, on unless overridden.
  readConfigurable[bool](MiniserveTlsConfigKey)

package miniserveSource:
  versions:
    "0.35.0":
      sourceRevision = "v" & MiniserveVersion
      sourceUrl = MiniserveCrateUrl
      sourceRepository = "https://github.com/svenstaro/miniserve.git"

  fetch:
    url: MiniserveCrateUrl
    sha256: MiniserveCrateSha256
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    # Edition 2024 needs rustc 1.85 or newer; the floor is the toolchain the
    # catalog's other cargo recipes are built with.
    "cargo >=1.92"
    "rustc >=1.92"
    # `ring` and `zstd-sys` compile C through the `cc` crate, and rustc
    # links through `cc` from PATH.
    "gcc >=11"

  config:
    tls: bool = true

  executable miniserve:
    discard

  build:
    setCurrentOwningPackageOverride("miniserveSource")
    try:
      let pkg = cargo_package(noDefaultFeatures = not miniserveTlsRequested())
      discard pkg.executable("miniserve")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
