## `typst` from source: the `typst` command, built from the `typst-cli`
## crate.
##
## The crate is `typst-cli` and the command is `typst`; the package this
## recipe realizes is `typst` (`packages/interfaces/typst`). The crate name
## appears only in the fetch URL, because that is the name crates.io
## publishes under.
##
## ## What the version pins, and where the digest comes from
##
## 0.15.1, the latest stable release and the version the interface's
## release-archive slice fetches. The crate's SHA-256 is crates.io's own
## published checksum for `typst-cli` 0.15.1 (the `cksum` of its index
## entry), and matched the downloaded `.crate`. The crate carries upstream's
## `Cargo.lock`; `cargo-vendor.manifest` beside this file pins every crate
## of it (397), generated with `nim r tools/cargo_vendor_manifest.nim`.
## `rust-version` is 1.92.
##
## ## Features, as configuration values
##
## Upstream's default features are `embedded-fonts` (the fonts Typst ships
## are compiled into the executable, so a document compiles on a machine
## with no fonts installed) and `http-server` (`typst watch` serves an HTML
## preview). Nixpkgs and Spack both build with the defaults. The two are the
## `embeddedFonts` and `httpServer` configuration values below, on by
## default, and the build passes `--no-default-features` with the features
## they select, so turning one off removes exactly that feature.
## `self-update` (replacing the executable from GitHub) is not offered: a
## packaged executable is updated by its package, and neither Nixpkgs nor
## Spack enables it.
##
## Typst Universe packages (`@preview/...`) are downloaded by the program
## at run time; that is why the executable carries a TLS stack.
##
## ## OpenSSL
##
## The download client is `native-tls`, so the closure has `openssl-sys`.
## Like Nixpkgs (`OPENSSL_NO_VENDOR`, the system `openssl`) and Spack
## (`depends_on("openssl")`), the recipe links the catalog's OpenSSL rather
## than upstream's `vendor-openssl` feature (`openssl-src`), and for the
## reason `packages/source/vaultwarden` gives: the sibling
## `packages/source/openssl` recipe is the one OpenSSL realization the
## catalog reviews and pins. Unlike Nixpkgs, it links it statically
## (`OPENSSL_STATIC`), so the executable runs from its store prefix without
## a run-time search path into the OpenSSL recipe's.
##
## The other C in the closure is `psm` (through `stacker`), compiled by the
## `cc` crate, hence `gcc`.
##
## ## The version stamp
##
## `typst --version` prints the release and a commit. `typst-utils`'s build
## script takes the commit from `TYPST_COMMIT_SHA`, and otherwise runs
## `git rev-parse` in whatever repository encloses the build, which here
## would be this catalog's own checkout. The recipe sets it to the release
## tag's commit, shortened as Nixpkgs does.
##
## Build status: not built. In the cloud sandbox (2026-12-10, path-mode
## tool provisioning) cargo vendored the closure and compiled the crates up
## to `openssl-sys`, which stopped because the sibling OpenSSL recipe had
## not been built: path mode has no realization for OpenSSL's own `zlib`
## library dependency. A build that provisions the sibling OpenSSL (from
## source, or at landing) is still owed.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  TypstVersion* = "0.15.1"
  TypstCrateUrl* =
    "https://static.crates.io/crates/typst-cli/typst-cli-" & TypstVersion &
    ".crate"
  TypstCrateSha256* =
    "d016f07e72530ffd9ab22899a65845d224df28895a9dc8db3551f99959348f55"
  TypstCommit* = "9dfd3a08500b7896045f907433cf7b4b02434fad"
    ## The commit tag `v0.15.1` names (a lightweight tag).
  EmbeddedFontsConfigKey* = "package.typstSource.embeddedFonts"
  HttpServerConfigKey* = "package.typstSource.httpServer"
  OpensslRecipe = "openssl"

func typstFeatures*(embeddedFonts, httpServer: bool): seq[string] =
  ## The cargo features the configuration values select. The build passes
  ## `--no-default-features`, so this list is the whole feature set.
  if embeddedFonts:
    result.add("embedded-fonts")
  if httpServer:
    result.add("http-server")

func typstEnv*(opensslPrefix: string): seq[(string, string)] =
  ## The catalog's OpenSSL, linked statically, and the commit stamp.
  @[
    ("OPENSSL_NO_VENDOR", "1"),
    ("OPENSSL_DIR", opensslPrefix),
    ("OPENSSL_STATIC", "1"),
    ("TYPST_COMMIT_SHA", TypstCommit[0 ..< 8]),
  ]

package typstSource:
  versions:
    "0.15.1":
      sourceRevision = "v" & TypstVersion
      sourceUrl = TypstCrateUrl
      sourceRepository = "https://github.com/typst/typst.git"

  fetch:
    url: TypstCrateUrl
    sha256: TypstCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # `psm` compiles C and assembly through the `cc` crate, and
    # `openssl-sys` runs the C preprocessor over OpenSSL's headers to read
    # its version.
    "gcc >=11"

  buildDeps:
    # What the executable links: the sibling recipe's OpenSSL.
    "openssl >=3.0"

  config:
    ## Compile Typst's own fonts into the executable (upstream's
    ## `embedded-fonts` feature, on by default).
    embeddedFonts: bool = true
    ## `typst watch`'s HTML preview server (upstream's `http-server`
    ## feature, on by default).
    httpServer: bool = true

  executable typst:
    discard

  build:
    setCurrentOwningPackageOverride("typstSource")
    try:
      let openssl = sourcePackageInstallPath(OpensslRecipe, "usr")
      let pkg = cargo_package(
        features = typstFeatures(
          readConfigurable[bool](EmbeddedFontsConfigKey),
          readConfigurable[bool](HttpServerConfigKey)),
        noDefaultFeatures = true,
        extraEnv = typstEnv(openssl))
      discard pkg.executable("typst")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
