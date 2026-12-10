## `kmon` from source.
##
## kmon is a terminal UI for the Linux kernel's modules: it lists what is
## loaded (`/proc/modules`), loads, unloads and blacklists modules through
## `modprobe`, `insmod` and `rmmod`, shows `modinfo`, and follows the
## kernel ring buffer through `dmesg`. Those are run-time tools found on the
## host's PATH; none of them is needed to build it. Linux only.
##
## ## Source and digest
##
## The crates.io crate `kmon` 1.7.1, the newest release (tag `v1.7.1`,
## 2024-12-15). Its SHA-256 is the `cksum` the crates.io index publishes
## for that version, and the downloaded bytes hash to the same value.
##
## ## What the closure needs
##
## 125 crates, all from crates.io, pinned by the `cargo-vendor.manifest`
## beside this file, which `nim r tools/cargo_vendor_manifest.nim
## <Cargo.lock>` generated from the crate's own `Cargo.lock` (every locked
## crate, including those only other platforms compile). The build is
## `cargo build --release --locked --offline`.
##
## No crate compiles C. The clipboard stack (`copypasta-ext`,
## `smithay-clipboard`) puts the `pkg-config` crate into two build scripts,
## but with the `dlopen` feature they resolve with, those scripts return
## before probing anything: neither `pkg-config` nor a Wayland or X11
## development package is a build input. The C compiler driver below is the
## linker rustc runs.
##
## ## The man page and completions are not built
##
## Upstream's `build.rs` writes `kmon.8` and the shell completions. The
## published crate leaves it out (`build = false`), so a build from the
## crate installs the executable alone. Nixpkgs builds from the git tag and
## installs both; the release archive `packages/interfaces/kmon` fetches
## carries them too.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/km/kmon/package.nix`) builds the same version
## with default features and no override options; this recipe has no
## options either, because upstream defines no cargo features. Nixpkgs'
## `libxcb` build input is not linked by this build. Spack has no kmon
## package.
##
## ## Verification
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/kmon --tool-provisioning=path` (repro 0.2.38) with rustc
## and cargo 1.97.0 and gcc 15.2.0 on PATH vendored the 125 crates from the
## manifest, compiled them offline and staged `kmon`, whose `--version`
## prints `kmon 1.7.1`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  KmonVersion* = "1.7.1"
  KmonCrateUrl* =
    "https://static.crates.io/crates/kmon/kmon-" & KmonVersion & ".crate"
  KmonCrateSha256* =
    "2642d815b3a85cdbd652811734fc758127110cfa48a4343960c13f382a8931ce"

package kmonSource:
  versions:
    "1.7.1":
      sourceRevision = "v" & KmonVersion
      sourceUrl = KmonCrateUrl
      sourceRepository = "https://github.com/orhun/kmon.git"

  fetch:
    url: KmonCrateUrl
    sha256: KmonCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain this package needs. Its crate closure is pure
    # Rust, so no C library is compiled.
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH, and an
    # action's PATH holds only what the recipe declares.
    "gcc >=11"

  config:
    discard

  executable kmon:
    discard

  build:
    setCurrentOwningPackageOverride("kmonSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("kmon")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
