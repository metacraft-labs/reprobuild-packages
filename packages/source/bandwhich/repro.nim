## `bandwhich` from source: bandwidth use per process, connection and host.
##
## bandwhich sniffs a network interface and shows, live in the terminal,
## which processes, connections and remote hosts use the bandwidth. On Linux
## it matches sockets to processes through `/proc`.
##
## ## What the version pins
##
## 0.23.1, upstream's newest release (tag `v0.23.1`). The source is the crate
## crates.io publishes, which carries its own `Cargo.lock` (the published
## lock resolves upstream's git-pinned test dependency `packet-builder` to
## its crates.io release, so the whole closure is registry crates). Its
## SHA-256 is the checksum crates.io publishes for it in the registry index;
## the bytes downloaded on 2026-12-10 hash to the same value.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins the 296 registry crates of
## that `Cargo.lock`, generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The C-bearing crates
## in it (`openssl-sys`, `zstd-sys`, `bzip2-sys`) are build dependencies of
## the Windows npcap download only, and macOS frameworks are macOS-only, so
## on Linux nothing compiles C and no library is linked: packet capture goes
## through `pnet`'s AF_PACKET sockets, not libpcap. The C toolchain below is
## rustc's linker driver.
##
## ## Features and generated files
##
## The crate's only feature, `ui_test`, is a test hook and off by default, so
## the recipe builds the defaults; Nixpkgs
## (`pkgs/by-name/ba/bandwhich/package.nix`) does the same and exposes no
## options, and Spack has no bandwhich package. So the recipe has no
## configuration. Upstream's `build.rs` writes the man page and shell
## completions into `$BANDWHICH_GEN_DIR`, else into cargo's `OUT_DIR`; the
## recipe leaves it at `OUT_DIR` and installs the executable alone, where
## Nixpkgs also installs `bandwhich.1` and the completions.
##
## ## At run time
##
## Packet capture and the `/proc` walk need `CAP_NET_RAW`, `CAP_NET_ADMIN`,
## `CAP_SYS_PTRACE` and `CAP_DAC_READ_SEARCH` (or root). Granting those is
## the operating system module's job, not this package's.
##
## ## Verification
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` with
## `--tool-provisioning=path` (rustc and cargo 1.97, gcc 15.2), and the
## result answered `bandwhich --version` with `bandwhich 0.23.1`.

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
    # rustc links the executable through `cc` from PATH; no crate compiles C
    # for a Linux target.
    "gcc >=11"
    # A `.crate` is a gzipped tarball: the fetch and the vendor step run
    # `tar`, which executes `gzip`.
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
