## `mergiraf` from source: the syntax-aware git merge driver.
##
## mergiraf parses the three sides of a conflicted merge with tree-sitter
## and merges the syntax trees, falling back to a line-based merge where it
## cannot. Git invokes it as a merge driver, and it runs `git` itself (the
## `git merge-file` fallback, `checkout-index`, `show`, `check-attr`), so
## `git` is a runtime dependency.
##
## ## Provenance
##
## 0.20.0, the latest release (tag `v0.20.0`, published to crates.io and to
## the Codeberg release page on 2026-09-26), the same version
## `packages/interfaces/mergiraf` fetches as a release binary. The source is
## the crates.io `.crate`. Its SHA-256 is the `cksum` that crates.io's index
## publishes for 0.20.0, and the bytes downloaded on 2026-12-10 hash to the
## same value. Built in the cloud sandbox (V2) on 2026-12-10: a path-mode
## build with the host's cargo and rustc 1.97.0 and GCC 15.2.0, whose
## `mergiraf --version` printed `mergiraf 0.20.0`. The executable needs only
## libc, libm and libgcc_s, and it reproduced, byte for byte, the expected
## result of all 315 merges under the crate's `tests/data/*/working`.
##
## ## What compiles C
##
## The tree-sitter runtime (`tree-sitter`, its `lib.c` amalgamation) and 45
## grammar crates, each of which compiles its generated `parser.c` and, for
## 32 of them, a hand-written `scanner.c` through the `cc` crate. None has a
## C++ scanner, so the catalog's `gcc` is the whole C toolchain; nothing
## else in the closure links a system library.
##
## ## `-fno-strict-aliasing`
##
## Several grammars (bash, haskell, html, php, ruby, starlark, xml and yaml
## at the pinned versions) vendor an old `tree_sitter/array.h` whose
## `array_push` breaks C's strict-aliasing rule. GCC 16 at `-O2` and above
## (and `cc` compiles release builds at `-O3`) miscompiles it into heap
## corruption at run time: upstream issue
## https://codeberg.org/mergiraf/mergiraf/issues/761, open at 0.20.0, fixed
## in tree-sitter's own copy of the header. The C compiles therefore get
## `CFLAGS=-fno-strict-aliasing`, which is what Nixpkgs
## (`pkgs/by-name/me/mergiraf`) sets through `NIX_CFLAGS_COMPILE`. The flag
## costs nothing measurable for the other compilers this recipe can meet.
##
## Nixpkgs builds from the Codeberg tag, where the workspace also holds the
## unpublished `mgf_dev` tool, so it passes `--bin mergiraf`; the published
## crate has only the one binary, so nothing needs selecting here. Neither
## Nixpkgs nor Spack (`repos/spack_repo/builtin/packages/mergiraf`, which
## stops at 0.16.3) exposes an option, and upstream's only cargo feature
## (`dev`) serves `mgf_dev`, so this recipe declares none either.
##
## ## The closure
##
## `cargo-vendor.manifest` pins the 202 crates of the crate's own
## `Cargo.lock`, generated with
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/mergiraf/cargo-vendor.manifest
##
## The lock pins `pin-project-lite` 0.2.17, which crates.io has since
## yanked. It is reached only from wasm-only crates, so it is vendored and
## never compiled; `--locked` builds accept a yanked version the lock
## already names.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MergirafVersion* = "0.20.0"
  MergirafCrateUrl* =
    "https://static.crates.io/crates/mergiraf/mergiraf-" & MergirafVersion &
    ".crate"
  MergirafCrateSha256* =
    "4a7be1108bbb7d636476c790bb512f80351433fabbc481fefe78a2e36eaacb0e"
  MergirafEnv* = @[("CFLAGS", "-fno-strict-aliasing")]
    ## The grammars' old `array.h` and GCC 16's alias analysis (see the
    ## header). `cc` appends `CFLAGS` to its own flags for every C compile.

package mergirafSource:
  versions:
    "0.20.0":
      sourceRevision = "v" & MergirafVersion
      sourceUrl = MergirafCrateUrl
      sourceRepository = "https://codeberg.org/mergiraf/mergiraf.git"

  fetch:
    url: MergirafCrateUrl
    sha256: MergirafCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain. The crate declares no rust-version;
    # its sources use APIs stabilized in Rust 1.91, and upstream builds its
    # releases with 1.91.1.
    "cargo >=1.92"
    "rustc >=1.92"
    when not defined(windows):
      # The tree-sitter runtime and the grammars compile C through the `cc`
      # crate. On the msvc target `cc` resolves `cl.exe` from the ambient
      # MSVC environment, so this entry would be an unused install there; on
      # gnu and darwin targets it is the compiler `cc` actually runs.
      "gcc >=11"

  config:
    discard

  executable mergiraf:
    discard

  build:
    setCurrentOwningPackageOverride("mergirafSource")
    try:
      let pkg = cargo_package(extraEnv = MergirafEnv)
      discard pkg.executable("mergiraf")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # The line-based fallback and the attribute lookups run `git`.
    "git"
