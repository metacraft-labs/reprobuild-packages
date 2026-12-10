## `rustscan` from source.
##
## RustScan (RustScan/RustScan) finds the open ports of a host quickly and
## then hands them to a scripting engine, by default `nmap`. The crate and
## the command are both `rustscan`.
##
## ## What the version pins
##
## 2.4.1, upstream's latest release, the version the catalog's pinned
## nixpkgs revision carries too.
##
## Upstream's `2.4.1` tag points at a commit whose `Cargo.toml` still says
## 2.3.0; the version bump is the next commit on `master`,
## b1f008a9c987f7e879ccf74bdab5ecfea9e74fb9 ("2.4.1"). The crate is that
## commit's tree: its `.cargo_vcs_info.json` names a commit GitHub does not
## serve (ddee3aad…), but every file it ships matches b1f008a's except
## `.gitignore` and the generated `src/generated.rs` (below), which upstream
## does not commit. `sourceRevision` therefore names b1f008a, not the tag.
##
## ## Where the digest comes from
##
## `RustscanCrateSha256` is the checksum crates.io's index publishes for
## `rustscan` 2.4.1 (its `cksum` field). The crate downloaded from
## static.crates.io on 2026-12-10 hashes to the same value.
##
## ## What the closure needs
##
## The 266 crates of the `Cargo.lock` the crate ships, all from crates.io,
## pinned in `cargo-vendor.manifest` beside this file
## (`nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`). The build is
## `--locked --offline`. Its DNS resolver speaks TLS through rustls and
## `ring`, which compiles C through the `cc` crate from the assembly it
## ships pregenerated, so the build needs a C compiler and no assembler;
## nothing links a system library.
##
## ## The build writes into the source tree
##
## Upstream's `build.rs` regenerates `src/generated.rs` (the UDP payload
## table, from `nmap-payloads`) inside the package directory and then runs
## `cargo fmt --all` there. The crate already ships that file, generated
## from the same `nmap-payloads`, so the rewrite reproduces it; with no
## `rustfmt` on `PATH` the formatting step fails quietly and the file stays
## unformatted, which compiles the same.
##
## ## At run time
##
## The default script runs `nmap` against the ports found. Nixpkgs
## (`pkgs/by-name/ru/rustscan/package.nix`) substitutes its nmap's store
## path into that script and skips four tests that need the network; the
## catalog has no `nmap` package yet, so this recipe leaves the script as
## upstream wrote it (`nmap` from `PATH`). `rustscan` still scans without
## nmap, and `--scripts none` prints the open ports alone. Spack has no
## rustscan package.
##
## ## Verification
##
## Not built: checked by its contract test only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RustscanVersion* = "2.4.1"
  RustscanCrateUrl* =
    "https://static.crates.io/crates/rustscan/rustscan-" & RustscanVersion &
    ".crate"
  RustscanCrateSha256* =
    "b420d7d6c167f21e395e66017cc1495e7887da669e40698a713a71d1563f1489"

package rustscanSource:
  versions:
    "2.4.1":
      # The commit the crate was cut from; see "What the version pins".
      sourceRevision = "b1f008a9c987f7e879ccf74bdab5ecfea9e74fb9"
      sourceUrl = RustscanCrateUrl
      sourceRepository = "https://github.com/RustScan/RustScan.git"

  fetch:
    url: RustscanCrateUrl
    sha256: RustscanCrateSha256
    # A `.crate` wraps its tree in one `<crate>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain. Every crate of the closure declares a
    # rust-version of 1.80 or less, so the catalog's default release builds
    # it.
    "cargo >=1.94"
    "rustc >=1.94"
    when not defined(windows):
      # `ring` compiles C through the `cc` crate, and rustc links through
      # `cc`. On the msvc target `cc` resolves `cl.exe` from the ambient
      # MSVC environment instead.
      "gcc >=11"
    # The vendor step unpacks the `.crate` gzip tarballs (tar execs gzip).
    "tar"
    "gzip"

  config:
    discard

  executable rustscan:
    discard

  build:
    setCurrentOwningPackageOverride("rustscanSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("rustscan")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
