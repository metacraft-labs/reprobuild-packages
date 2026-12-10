## `choose` from source.
##
## choose, the field picker (theryangeary/choose): a friendlier `cut`, and
## for field selection a smaller `awk`. The crate, the command and the
## package are all `choose`.
##
## ## What the version pins
##
## 1.3.7, upstream's newest tag and its newest crates.io release. The
## digest below is the checksum crates.io publishes for
## `choose-1.3.7.crate`, and the downloaded bytes matched it.
##
## ## What the closure needs
##
## 31 crates.io crates, all pure Rust: no `cc`, `cmake` or `bindgen` in the
## build graph. The executable is still linked through a C compiler driver
## (rustc's default linker on gnu and darwin targets).
##
## Prior art: Nixpkgs `pkgs/by-name/ch/choose/package.nix` (1.3.7, no
## build inputs or feature flags). Spack has no `choose` package. The crate
## declares no Cargo features, so there is no option to mirror.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` with
## `--tool-provisioning=path` (cargo and rustc 1.97.0, gcc 15.2) took 85 s;
## the built command reported `choose 1.3.7`, and `echo a:b | choose -f : 1`
## printed `b`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ChooseVersion* = "1.3.7"
  ChooseCrateUrl* =
    "https://static.crates.io/crates/choose/choose-" & ChooseVersion &
    ".crate"
  ChooseCrateSha256* =
    "d6b78d30d8479d5f57cd1e26192944220a43e641e13ac1274360d9ddd019b81f"

package chooseSource:
  versions:
    "1.3.7":
      sourceRevision = "v" & ChooseVersion
      sourceUrl = ChooseCrateUrl
      sourceRepository = "https://github.com/theryangeary/choose.git"

  fetch:
    url: ChooseCrateUrl
    sha256: ChooseCrateSha256
    # A `.crate` is a gzipped tar whose single top-level directory is
    # `<name>-<version>`.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain.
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

  executable choose:
    discard

  build:
    setCurrentOwningPackageOverride("chooseSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("choose")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
