## comrak, a CommonMark and GitHub Flavored Markdown parser and renderer in
## Rust, from the upstream release.
##
## The `comrak` command converts Markdown to HTML, XML or normalized
## CommonMark, with the GitHub extensions (tables, strikethrough,
## autolinks, task lists, footnotes) behind options such as `--gfm`.
##
## Source: the `comrak` 1.4.0 crate from crates.io. Its SHA-256 is the
## checksum the crates.io index publishes for that release (`cksum`), and
## it was recomputed over the downloaded crate. The crate records the
## upstream commit tagged `v1.4.0`. The `cargo-vendor.manifest` beside this
## file was generated from the `Cargo.lock` inside the crate with
## `tools/cargo_vendor_manifest.nim`: 170 crates, every checksum the one
## the lockfile and the crates.io index carry. Upstream's lockfile pins
## serde 1.0.229, which crates.io has since yanked; a yanked crate still
## downloads and the vendored, `--locked` build does not consult the index.
##
## Build status: built in the cloud sandbox (V2). A path-mode `repro build`
## of this recipe with cargo and rustc 1.97 and GCC 15.2 vendored the 170
## crates of the manifest, compiled the bundled Oniguruma and installed
## `comrak`, whose `--version` reports 1.4.0, and it rendered a test
## document with the expected headings.
##
## ## What the closure needs
##
## The default features (`cli`, `syntect-onig`, `bon`) build the command
## with syntax highlighting through syntect's Oniguruma backend. `onig_sys`
## then compiles the Oniguruma copy it bundles (6.9.10) through the `cc`
## crate, which is why `gcc` is declared outside Windows; on the msvc
## target `cc` resolves `cl.exe` from the ambient MSVC environment, as in
## the taplo recipe. `codspeed`, the other crate in the lockfile that
## compiles C, is reached only through a benchmark dev-dependency and is
## not built. No crate in the closure runs bindgen or CMake.
##
## ## Prior art
##
## nixpkgs (`pkgs/by-name/co/comrak`) builds the same default features from
## the GitHub tag and links the system `oniguruma` through `pkg-config`
## (its Rust setup hook exports `RUSTONIG_SYSTEM_LIBONIG=1`). This catalog
## has no `oniguruma` package, so the recipe builds the bundled copy and
## needs no `pkg-config`. Spack has no comrak package and nixpkgs no
## override arguments, so the recipe offers no configurables; the feature
## set is upstream's default.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ComrakVersion* = "1.4.0"
  ComrakCrateUrl* =
    "https://static.crates.io/crates/comrak/comrak-" & ComrakVersion &
    ".crate"
  ComrakCrateSha256* =
    "dc179d5a9febc067dc026c37f750662d63cafa8f35ebe6ff797acb44d38e195f"
  ComrakSourceRepository* = "https://github.com/kivikakk/comrak"

package comrakSource:
  versions:
    "1.4.0":
      sourceRevision = "v" & ComrakVersion
      sourceUrl = ComrakCrateUrl
      sourceRepository = ComrakSourceRepository

  fetch:
    url: ComrakCrateUrl
    sha256: ComrakCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain; 1.89 is the crate's `rust-version`
    # and the highest any crate in the lockfile declares.
    "cargo >=1.89"
    "rustc >=1.89"
    when not defined(windows):
      # `onig_sys` compiles the bundled Oniguruma through the `cc` crate.
      # On the msvc target `cc` resolves `cl.exe` from the ambient MSVC
      # environment, so this entry would be an unused install there.
      "gcc >=11"

  config:
    discard

  executable comrak:
    ## Converts Markdown to HTML, XML or CommonMark.
    discard

  build:
    setCurrentOwningPackageOverride("comrakSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("comrak")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
