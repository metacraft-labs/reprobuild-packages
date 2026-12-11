## `bandwhich` from source: per-process, per-connection bandwidth use in the
## terminal.
##
## Upstream is `imsnif/bandwhich` (MIT). The crate on crates.io and the
## command are both `bandwhich`; the package this recipe realizes is
## `packages/interfaces/bandwhich`.
##
## ## What the version and the digest pin
##
## 0.23.1, the latest stable release (tag `v0.23.1`) and the version
## nixpkgs carries. The `.crate` SHA-256 below is the checksum crates.io's
## index publishes for `bandwhich 0.23.1`; the downloaded crate was hashed
## and matched it (2026-12-10).
##
## ## What the closure needs
##
## 296 crates, vendored from the manifest beside this file, which
## `tools/cargo_vendor_manifest.nim` generated from the `Cargo.lock` inside
## the crate. The lockfile also lists `openssl-sys` and `zstd-sys`, but only
## the Windows build dependencies (`http_req`, `zip`, which fetch the Npcap
## SDK) reach them; on x86_64-linux-gnu nothing in the normal or build graph
## compiles C, so the only C tool is the driver rustc links the executable
## through. `build.rs` renders the man page and shell completions into
## `OUT_DIR` with clap; it needs no tool beyond the Rust toolchain.
##
## ## What it needs at run time
##
## bandwhich sniffs an interface through a raw packet socket and maps
## connections to processes through `/proc`, so it needs `CAP_NET_RAW` and
## `CAP_NET_ADMIN` (and `CAP_SYS_PTRACE`/`CAP_DAC_READ_SEARCH` to see other
## users' processes) when it runs. Granting those belongs to the system that
## installs it, not to this build.
##
## ## Nixpkgs prior art
##
## `pkgs/by-name/ba/bandwhich/package.nix` builds the same release with no
## feature flags and sets `BANDWHICH_GEN_DIR` so that its install phase can
## pick up the generated man page and completions. This recipe publishes the
## command only, so it leaves the generated files in `OUT_DIR`. Nixpkgs
## exposes no override options and Spack has no package, so there is no
## option to mirror.
##
## Built in the cloud sandbox (V2): `repro build packages/source/bandwhich` with
## `--tool-provisioning=path`, then `bandwhich --version` (2026-12-10). Path
## mode only; Nix- and tarball-mode builds were not run.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BandwhichVersion* = "0.23.1"
  BandwhichCrateUrl* =
    "https://static.crates.io/crates/bandwhich/bandwhich-" & BandwhichVersion &
    ".crate"
  BandwhichCrateSha256* =
    "3b85de09875273af753083195f08b5b5d553e92afeea2666070627e8fcafce22"

package bandwhichSource:
  versions:
    "0.23.1":
      sourceRevision = "v" & BandwhichVersion
      sourceUrl = BandwhichCrateUrl
      sourceRepository = "https://github.com/imsnif/bandwhich.git"

  fetch:
    url: BandwhichCrateUrl
    sha256: BandwhichCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH, and an
    # action's PATH holds only what the recipe declares.
    "gcc >=11"
    # The vendor step unpacks each `.crate` (gzip tarballs; tar execs gzip).
    "tar"
    "gzip"

  config:
    discard

  executable bandwhich:
    discard

  build:
    setCurrentOwningPackageOverride("bandwhichSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("bandwhich")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
