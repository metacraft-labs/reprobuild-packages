## `serie` from source: the `serie` command.
##
## serie draws a repository's commit graph in the terminal, using the
## terminal's image protocol (iTerm2 inline images or kitty graphics). It
## reads the repository by running the `git` executable (`log`,
## `show-ref`, `branch --show-current`, `diff`, `ls-tree`, ...), so `git`
## is a runtime dependency of the command rather than a build one.
## `branch --show-current` needs git 2.22 or newer.
##
## ## Provenance
##
## 0.11.1, the latest release (tag `v0.11.1`, published to crates.io on
## 2026-11-29). The source is the crates.io `.crate`. Its SHA-256 is the
## `cksum` that crates.io's index publishes for 0.11.1, and the bytes
## downloaded on 2026-12-10 hash to the same value. Built in the cloud
## sandbox (V2) on 2026-12-10: a path-mode build with the host's cargo and
## rustc 1.97.0 and GCC 15.2.0, whose `serie --version` printed
## `serie 0.11.1`. The executable needs only libc and libgcc_s.
##
## ## What is compiled
##
## The crate has no cargo features and no build script, and nothing in its
## closure compiles C: the clipboard support (arboard with
## `wayland-data-control`) talks to X11 and Wayland through pure-Rust
## protocol crates, so neither libxcb nor libwayland is linked. A C
## compiler is still needed as rustc's linker driver. Nixpkgs
## (`pkgs/by-name/se/serie`) builds it the same way, with no build inputs
## and no options to mirror; Spack has no serie package.
##
## ## The closure
##
## `cargo-vendor.manifest` pins the 294 crates of the crate's own
## `Cargo.lock`, generated with
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/serie/cargo-vendor.manifest
##
## The lock pins serde, serde_core and serde_derive 1.0.229, which
## crates.io has since yanked; `--locked` builds accept a yanked version
## the lock already names, and the archives are still served.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SerieVersion* = "0.11.1"
  SerieCrateUrl* =
    "https://static.crates.io/crates/serie/serie-" & SerieVersion & ".crate"
  SerieCrateSha256* =
    "23f6c5f1630fce91caba5b2e9cc166b1e3eefe29b1c80bef488bad994b6937ab"

package serieSource:
  versions:
    "0.11.1":
      sourceRevision = "v" & SerieVersion
      sourceUrl = SerieCrateUrl
      sourceRepository = "https://github.com/lusingander/serie.git"

  fetch:
    url: SerieCrateUrl
    sha256: SerieCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain. The crate declares rust-version 1.88.
    "cargo >=1.92"
    "rustc >=1.92"
    when not defined(windows):
      # No crate compiles C, but rustc links the executable through `cc`
      # from PATH on gnu and darwin targets. On the msvc target the linker
      # comes from the ambient MSVC environment.
      "gcc >=11"

  config:
    discard

  executable serie:
    discard

  build:
    setCurrentOwningPackageOverride("serieSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("serie")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # serie reads the repository by running `git`.
    "git >=2.22"
