## `hexyl` from source.
##
## hexyl, the colored terminal hex viewer (sharkdp/hexyl). The crate, the
## command and the package are all `hexyl`.
##
## ## What the version pins
##
## 0.17.0, upstream's newest tag and its newest crates.io release. The
## digest below is the checksum crates.io publishes for
## `hexyl-0.17.0.crate`, and the downloaded bytes matched it.
##
## ## What the closure needs
##
## 67 crates.io crates, all pure Rust: no `cc`, `cmake` or `bindgen` in the
## build graph. The executable is still linked through a C compiler driver
## (rustc's default linker on gnu and darwin targets). The crate's
## `rust-version` is 1.88.
##
## Prior art: Nixpkgs `pkgs/by-name/he/hexyl/package.nix` (0.17.0, no build
## inputs or feature flags; `pandoc` only renders the man page). Spack has
## no `hexyl` package. The crate declares no Cargo features, so there is no
## option to mirror. This recipe publishes the command only, not the man
## page or completions.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` with
## `--tool-provisioning=path` (cargo and rustc 1.97.0, gcc 15.2) took 169 s;
## the built command reported `hexyl 0.17.0`, and it dumped three bytes read
## from stdin.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HexylVersion* = "0.17.0"
  HexylCrateUrl* =
    "https://static.crates.io/crates/hexyl/hexyl-" & HexylVersion & ".crate"
  HexylCrateSha256* =
    "e0df0c7b9afa020673c0942ae257a938b257d79e6395d8f1b8b45898f3391c5e"

package hexylSource:
  versions:
    "0.17.0":
      sourceRevision = "v" & HexylVersion
      sourceUrl = HexylCrateUrl
      sourceRepository = "https://github.com/sharkdp/hexyl.git"

  fetch:
    url: HexylCrateUrl
    sha256: HexylCrateSha256
    # A `.crate` is a gzipped tar whose single top-level directory is
    # `<name>-<version>`.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain (the crate needs rustc 1.88).
    "cargo >=1.92"
    "rustc >=1.92"
    when not defined(windows):
      # rustc links a native executable through `cc` from PATH on gnu and
      # darwin targets, and an action's PATH holds only what the recipe
      # declares. On the msvc target the linker comes from the MSVC
      # environment the dev environment activates.
      "gcc >=11"

  config:
    discard

  executable hexyl:
    discard

  build:
    setCurrentOwningPackageOverride("hexylSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("hexyl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
