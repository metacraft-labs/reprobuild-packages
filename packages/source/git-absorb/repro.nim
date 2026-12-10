## git-absorb from source: `git commit --fixup`, but automatic.
##
## Version 0.9.0, the latest stable release. The source is the crates.io
## `.crate`, the tree the lockfile's own checksums are computed against.
## Its SHA-256 is the `cksum` crates.io publishes for git-absorb 0.9.0 in its
## index, and it matched the bytes downloaded on 2026-12-10.
##
## Build status: not built. Its cargo step was replayed by hand on 2026-12-10
## (`cargo build --release --locked`, rustc 1.97, 51 s on two jobs): the
## binary reported `git-absorb 0.9.0`, linked the host's zlib through
## pkg-config, and created a `fixup!` commit in a test repository.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins all 100 crates of the
## upstream `Cargo.lock` by URL and SHA-256, generated with
## `tools/cargo_vendor_manifest.nim`. Refresh it on a version bump:
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/git-absorb/cargo-vendor.manifest
##
## ## Native libraries
##
## git-absorb takes `git2` with its default features off, so libgit2 is
## built without HTTPS or SSH transports and needs no OpenSSL. Nixpkgs
## (`pkgs/by-name/gi/git-absorb`) links the system libgit2 and zlib; the
## catalog carries no libgit2, so `libgit2-sys` compiles the libgit2 1.9
## sources it bundles with the C compiler, and zlib is the catalog's, found
## through pkg-config, as in Nixpkgs. Spack has no git-absorb package.
##
## Nixpkgs also builds the manual page from the tagged tree with asciidoc
## and generates shell completions by running the binary. The `.crate` does
## not carry the page's source, so this recipe installs the command only;
## `git absorb --gen-completions <shell>` prints the completions at run
## time. Neither Nixpkgs nor Spack exposes a configuration switch for
## git-absorb, so this recipe declares none.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitAbsorbVersion* = "0.9.0"
  GitAbsorbCrateUrl* = "https://static.crates.io/crates/git-absorb/git-absorb-" &
    GitAbsorbVersion & ".crate"
  GitAbsorbCrateSha256* =
    "79240767bdb4a478471988f1deb64d2202c94fa627928891a652af44246d0f85"
  GitAbsorbVendoredCrates* = 100

package gitAbsorbSource:
  versions:
    "0.9.0":
      sourceRevision = GitAbsorbVersion
      sourceUrl = GitAbsorbCrateUrl
      sourceRepository = "https://github.com/tummychow/git-absorb.git"

  fetch:
    url: "https://static.crates.io/crates/git-absorb/git-absorb-0.9.0.crate"
    sha256: "79240767bdb4a478471988f1deb64d2202c94fa627928891a652af44246d0f85"
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    # Upstream's minimum is rustc 1.74.1; the catalog's toolchain floor is
    # the one its other cargo recipes declare.
    "cargo >=1.92"
    "rustc >=1.92"
    # `libgit2-sys` and `libz-sys` compile C through the `cc` crate, and
    # rustc links through `cc`.
    "gcc >=11"
    # How `libz-sys` finds the catalog's zlib.
    "pkg-config"

  buildDeps:
    "zlib >=1.2"

  config:
    discard

  executable `git-absorb`:
    discard

  build:
    setCurrentOwningPackageOverride("gitAbsorbSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("git-absorb")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "zlib >=1.2"
    "git"
