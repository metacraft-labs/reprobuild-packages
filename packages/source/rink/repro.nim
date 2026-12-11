## `rink` from source.
##
## rink is a unit-aware calculator and unit converter
## (https://github.com/tiffany352/rink-rs, now developed at
## https://codeberg.org/tiffany352/rink). The crate `rink` is the
## command-line program and `rink-core` the library it drives; the package
## this recipe realizes is `rink` (`packages/interfaces/rink`), and the one
## command it installs is `rink`.
##
## ## What the version pins
##
## 0.9.0, the latest release (2026-04-25, tag `v0.9.0`) and the version the
## interface's release zip pins. The SHA-256 of the crate is the one
## crates.io publishes in its index (`cksum`) for `rink` 0.9.0; the crate
## downloaded from static.crates.io hashes to it.
##
## ## Data files
##
## Upstream's default `bundle-files` feature compiles the unit definitions,
## the fallback currency table and the date patterns into the executable,
## so the command needs no file beside it. Upstream's packaging notes
## suggest installing them under `/usr/share/rink` instead; that is the
## Makefile route of the git tree, which the crate does not carry, so the
## recipe keeps the default, as Nixpkgs does.
##
## ## Currency data and the network
##
## rink links libcurl unconditionally: the command can download current
## exchange rates. It does so only when asked, with `--fetch-currency` or by
## answering the interactive prompt (`behavior = "prompt"` is upstream's
## default); a one-shot query never downloads, and `enabled = false` under
## `[currency]` in `~/.config/rink/config.toml` turns currency loading off.
## There is no cargo feature that leaves the HTTP client out, so the recipe
## cannot switch it off at build time. The build itself never reaches the
## network: the closure is vendored and cargo runs `--offline`.
##
## ## Libraries
##
## * OpenSSL, which libcurl uses for TLS, is the catalog's `openssl`, found
##   by `openssl-sys` through `OPENSSL_DIR` and linked dynamically, so the
##   system's one OpenSSL serves rink too (`OPENSSL_NO_VENDOR=1` keeps
##   `openssl-sys` from ever choosing a vendored copy).
## * libcurl is the copy `curl-sys` bundles (curl 8.6.0), compiled in, made
##   explicit with the `curl/static-curl` feature. `curl-sys` finds a system
##   libcurl only through pkg-config; Nixpkgs gives rink none on Linux, so
##   it compiles the bundled copy too. The feature makes that independent of
##   whatever a build host happens to have installed.
## * zlib is the copy `libz-sys` bundles, compiled in (`LIBZ_SYS_STATIC=1`),
##   for the same reason and with the same result as in Nixpkgs.
##
## Upstream's release executable, the `rink` interface's other realization,
## instead expects the host to provide OpenSSL 3, zlib and glibc 2.39 or
## newer; the interface lists those requirements.
##
## Prior art: Nixpkgs (`pkgs/by-name/ri/rink/package.nix`) builds the same
## version from the git tag with OpenSSL and ncurses as inputs, and renders
## man pages with asciidoctor from the repository's `docs/`. ncurses is not
## linked by anything in the closure (`rustyline` is built without its
## default features), and the crate does not ship `docs/`, so neither is
## carried here. Spack has no package for rink.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## `Cargo.lock` the crate ships (141), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`. `curl-sys`, `libz-sys` and `openssl-sys` compile C
## through the `cc` crate, and rustc links through the same `gcc`.
##
## Not built: in the cloud sandbox (2026-12-10) `repro build
## --tool-provisioning=path` could not build the sibling `openssl` recipe
## this build links against. Path mode has no realization for its library
## dependency `zlib`, and the `zlib` recipe, like `openssl`'s, declares
## `zig >=0.13 <0.14` for its cross targets, which path mode takes from
## PATH, where no zig 0.13 was available. The crate digest, the vendored
## closure and the contract test are checked; no binary of this recipe has
## been run.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  RinkVersion* = "0.9.0"
  RinkCrateUrl* =
    "https://static.crates.io/crates/rink/rink-" & RinkVersion & ".crate"
  RinkCrateSha256* =
    "66f39a05f5460146d08c203319f8c5e6b3137f61b3c06c94d45b5d5737dc4898"
  RinkSourceRepository* = "https://codeberg.org/tiffany352/rink.git"
  RinkFeatures* = ["curl/static-curl"]
  OpensslRecipe = "openssl"

proc rinkEnv*(opensslPrefix: string): seq[(string, string)] =
  ## Where `openssl-sys` finds OpenSSL, and the bundled zlib.
  @[
    ("OPENSSL_DIR", opensslPrefix),
    ("OPENSSL_NO_VENDOR", "1"),
    ("LIBZ_SYS_STATIC", "1"),
  ]

package rinkSource:
  versions:
    "0.9.0":
      sourceRevision = "v" & RinkVersion
      sourceUrl = RinkCrateUrl
      sourceRepository = RinkSourceRepository

  fetch:
    url: RinkCrateUrl
    sha256: RinkCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain.
    "cargo >=1.92"
    "rustc >=1.92"
    # `curl-sys`, `libz-sys` and `openssl-sys` compile C through the `cc`
    # crate, and rustc links through the same driver.
    "gcc >=11"

  buildDeps:
    "openssl >=3.0"

  config:
    discard

  executable rink:
    discard

  build:
    setCurrentOwningPackageOverride("rinkSource")
    try:
      let pkg = cargo_package(
        features = @RinkFeatures,
        extraEnv = rinkEnv(sourcePackageInstallPath(OpensslRecipe, "usr")))
      discard pkg.executable("rink")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl >=3.0"
