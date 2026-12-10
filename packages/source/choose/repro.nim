## `choose` from source.
##
## choose picks fields out of lines by index or range, the everyday
## replacement for `cut` and simple `awk '{print $2}'` (theryangeary/choose).
## This recipe realizes the `choose` interface (`packages/interfaces/choose`)
## by building the same release that interface's binary provides.
##
## ## What the version pins
##
## 1.3.7, upstream's newest release, fetched as the crate crates.io
## publishes. The SHA-256 is the checksum the crates.io registry index
## records for `choose 1.3.7`; the downloaded crate matched it.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## crate's `Cargo.lock` (31), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`. The closure is pure Rust, so the only C tool is the
## linker driver.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/ch/choose/package.nix` is a plain
## `buildRustPackage` with no inputs, features or override arguments, and
## this recipe has none either. Spack has no choose package.
##
## Verification: built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/choose --tool-provisioning=path` with the engine of
## reprobuild 0.2.38, rustc and cargo 1.99 and gcc 16.2 from nixpkgs on PATH,
## default configuration. The built command's `--version` answered `choose
## 1.3.7` and `echo a:b | choose -f : 1` printed `b`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ChooseVersion* = "1.3.7"
  ChooseCrateUrl* =
    "https://static.crates.io/crates/choose/choose-" & ChooseVersion & ".crate"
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
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH (upstream's
    # default linker on linux-gnu), and an action's PATH holds only what
    # the recipe declares. The closure itself compiles no C.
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
