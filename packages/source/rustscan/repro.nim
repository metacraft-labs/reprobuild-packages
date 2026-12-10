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
## `cargo fmt --all` there. The rewrite is not a no-op: the copy the crate
## ships differs in one payload from what its own `nmap-payloads`
## generates, and the binary embeds the regenerated table, as upstream's
## own build of the crate does. With no `cargo fmt` available the
## formatting step fails quietly and the file stays unformatted, which
## compiles the same.
##
## Reprobuild fails an edge that writes into the extracted source by
## default, so the recipe clears the read-only source root of its cargo
## compile and install edges, both of which run the build script. Nixpkgs
## builds in a writable copy of the source and needs no such step.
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
## Built in the cloud sandbox (V2): `repro build` in path mode on Linux
## x86_64, with Rust 1.97.0 and gcc 15.2 from the build host, the 266 crates
## vendored from the manifest beside this file and
## `cargo build --locked --offline`. The resulting binary reports
## `rustscan 2.4.1` and links only libc, libm and libgcc_s. Before the source
## write above was declared, the same build failed on it.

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
      # `build.rs` rewrites `src/generated.rs` and runs `cargo fmt --all`
      # in the package directory, during the compile and again during the
      # install (see "The build writes into the source tree"). Neither
      # edge may treat the extracted source as read-only: the exception
      # `allowSourceWrites = true` makes in the autotools and CMake
      # constructors, which `cargo_package` does not take.
      for edge in [pkg.compileEdge, pkg.installEdge]:
        setRegisteredActionReadOnlyRoots(edge.id, newSeq[string]())
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
