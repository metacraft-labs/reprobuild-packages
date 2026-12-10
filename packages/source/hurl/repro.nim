## `hurl` from source.
##
## Hurl (Orange-OpenSource/hurl) runs HTTP requests written in a plain-text
## `.hurl` file and checks their responses: status, headers, JSONPath and
## XPath queries over the body. The crate and the command are both `hurl`.
## `hurlfmt`, upstream's formatter, is a separate crate this recipe does
## not build.
##
## ## What the version pins, and why not the newest release
##
## 8.0.1. Hurl 8.1.0 (2026-10-28) declares `rust-version = "1.99.1"`, and
## the newest Rust the catalog realizes is 1.97.1; 8.0.0 and 8.0.1 declare
## 1.95.0, which that release satisfies. Moving to 8.1 waits on the catalog's
## Rust toolchain, not on this recipe. The `cargo`/`rustc` ranges below
## start at 1.95 so that they select the catalog's 1.97.1 rather than its
## default 1.94.0.
##
## ## Where the digest comes from
##
## `HurlCrateSha256` is the checksum crates.io's index publishes for `hurl`
## 8.0.1 (its `cksum` field). The crate downloaded from static.crates.io on
## 2026-12-10 hashes to the same value.
##
## ## What the executable links
##
## Hurl drives libcurl and parses HTML and XML with libxml2, both as shared
## libraries of the catalog's own recipes:
##
## * `curl-sys` asks pkg-config for `libcurl`. When pkg-config cannot find
##   it, the crate does not fail: it compiles the curl sources it bundles.
##   `PKG_CONFIG_LIBDIR` therefore names the catalog's install mirrors and
##   nothing else, so neither a host `libcurl` nor a bundled one can stand
##   in for the catalog's; a build is checked by the `NEEDED libcurl.so.4`
##   entry of the executable.
## * The `libxml` crate asks pkg-config for `libxml-2.0` and generates its
##   bindings from those headers with bindgen, which loads `libclang`
##   (hence the `libclang` entry, the catalog identity for that library).
##   Hurl calls libxml2's HTML parser (`htmlReadMemory`), so it needs a
##   libxml2 built with HTML support.
## * The `curl` crate's default `ssl` feature initialises OpenSSL through
##   `openssl-sys`, and libcurl itself links OpenSSL; both are the catalog's
##   `openssl`, named through `OPENSSL_DIR`, so one OpenSSL is loaded.
## * `libz-sys` (through `curl-sys`) finds the catalog's `zlib` through
##   pkg-config as well.
##
## Hurl's `static-openssl` feature (OpenSSL compiled into the executable)
## stays off, as in Nixpkgs. The executable needs those four libraries at
## run time, which is what `runtimeDeps:` declares. The catalog's libcurl is
## built without nghttp2, so `hurl --http2` is unavailable with it.
##
## ## The dependency closure
##
## The 187 crates of the `Cargo.lock` the crate ships, all from crates.io,
## pinned in `cargo-vendor.manifest` beside this file
## (`nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`). The build is
## `--locked --offline`.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/hu/hurl/package.nix`) builds upstream's
## repository with the same libraries (curl, libxml2, openssl), pkg-config
## and bindgen's hook, no Cargo feature, and its tests off (they need
## upstream's test server). It also installs hurl's man pages and shell
## completions; the published crate carries neither, so this recipe
## installs the executable alone. Spack has no hurl package.
##
## ## Verification
##
## Not built: path-mode `repro build` has no realization for the `libclang`
## build dependency (a library identity with only a Nix arm), and the build
## host could not evaluate Nix. Checked by its contract test only.
##
## Outside `repro`, a `cargo build --locked --release` of the crate with
## this recipe's environment, against the catalog's curl, OpenSSL and zlib
## (each built by `repro build`), libxml2 built with the catalog's configure
## options and the build host's libclang 21, gave a binary reporting
## `hurl 8.0.1 (x86_64-pc-linux-gnu) libcurl/8.14.1 OpenSSL/3.5.9 zlib/1.3.1`
## that passed a `.hurl` file (status, header and XPath-over-HTML asserts)
## against a local HTTP server.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  HurlVersion* = "8.0.1"
  HurlCrateUrl* =
    "https://static.crates.io/crates/hurl/hurl-" & HurlVersion & ".crate"
  HurlCrateSha256* =
    "ecf3f420a81c1ee22868fba85872fb7146bd4f4bc1185de579655a4c71849e8a"
  HurlLinkedRecipes* = ["curl", "libxml2", "openssl", "zlib"]
    ## The catalog recipes whose shared libraries the executable links;
    ## their install mirrors are the only place pkg-config looks.

proc hurlPkgConfigLibdir*(): string =
  ## `PKG_CONFIG_LIBDIR`: the `pkgconfig` directories of the linked
  ## recipes' install mirrors, `lib` and `lib64` both (a native OpenSSL
  ## installs into `lib64`). It replaces pkg-config's default search path,
  ## so a host `.pc` file is never consulted.
  var dirs: seq[string] = @[]
  for recipe in HurlLinkedRecipes:
    for libdir in ["lib", "lib64"]:
      dirs.add(sourcePackageInstallPath(recipe, "usr", libdir, "pkgconfig"))
  dirs.join(":")

proc hurlBuildEnv*(): seq[(string, string)] =
  ## Where the `*-sys` crates find the catalog's libraries.
  @[
    ("PKG_CONFIG_LIBDIR", hurlPkgConfigLibdir()),
    # `openssl-sys` reads OPENSSL_DIR before pkg-config; NO_VENDOR keeps it
    # from compiling `openssl-src` should a feature ever ask for it.
    ("OPENSSL_NO_VENDOR", "1"),
    ("OPENSSL_DIR", sourcePackageInstallPath("openssl", "usr")),
  ]

package hurlSource:
  versions:
    "8.0.1":
      sourceRevision = HurlVersion
      sourceUrl = HurlCrateUrl
      sourceRepository = "https://github.com/Orange-OpenSource/hurl.git"

  fetch:
    url: HurlCrateUrl
    sha256: HurlCrateSha256
    # A `.crate` wraps its tree in one `<crate>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The crate declares rust-version 1.95.0: the catalog's 1.97.1 release.
    "cargo >=1.95"
    "rustc >=1.95"
    # The `cc` crate compiles `native/libxml.c`, and rustc links through
    # `cc`.
    "gcc >=11"
    # `curl-sys`, `libxml` and `libz-sys` probe their libraries with it.
    "pkg-config"
    # bindgen, in the `libxml` crate's build script, loads libclang.
    "libclang"
    # The vendor step unpacks the `.crate` gzip tarballs (tar execs gzip).
    "tar"
    "gzip"

  buildDeps:
    # What the executable LINKS, each a sibling recipe of this catalog.
    "curl"
    "libxml2"
    "openssl >=3.0"
    "zlib"

  config:
    discard

  executable hurl:
    discard

  build:
    setCurrentOwningPackageOverride("hurlSource")
    try:
      let pkg = cargo_package(extraEnv = hurlBuildEnv())
      discard pkg.executable("hurl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "curl"
    "libxml2"
    "openssl"
    "zlib"
