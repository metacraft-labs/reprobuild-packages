## `git-branchless` from source: smartlog, undo, stacked commits and the
## other branchless-workflow subcommands of one `git-branchless` command.
##
## ## What the version pins
##
## 0.11.1, upstream's newest release (git tag `v0.11.1`, commit 69eaf9cb),
## from the crate it publishes on crates.io. The SHA-256 below is the
## checksum the crates.io index records for that crate (the registry's
## published digest); the crate downloaded here (2026-12-10) matched it.
## The crate carries upstream's `Cargo.lock`, and every one of its sibling
## crates (`git-branchless-lib`, `-hook`, `-smartlog`, ... all 0.11.1) is
## pulled from crates.io as well, so the closure is crates.io only.
##
## Build status: built in the cloud sandbox (V2), in about 20 minutes with
## two cargo jobs; the executable links only the C library, libm and
## libgcc_s.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of that
## `Cargo.lock` (481), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`; each digest is the
## lock's checksum, which the crates.io index confirms. The build is
## `--locked --offline`. `rust-version` is 1.86 (edition 2024).
##
## ## The C libraries: libgit2, zlib and SQLite, all built from the crates
##
## `git2` is used with `default-features = false`, so neither its `https`
## nor its `ssh` feature is on: libgit2 reaches no remote itself (fetches
## and pushes go through the `git` command), and nothing in the closure
## links OpenSSL or libssh2. Three C libraries are compiled by build
## scripts through the `cc` crate, which is why the recipe needs a C
## compiler and `ar`:
##
## * libgit2 1.9.2, from the copy in `libgit2-sys`. Its build script would
##   instead link any libgit2 1.9.x that pkg-config finds; the recipe sets
##   `LIBGIT2_NO_PKG_CONFIG=1` so a host library can never be picked up.
## * zlib 1.3.1, from the copy in `libz-sys`. Its build script would link
##   the host's `-lz` whenever one links; `LIBZ_SYS_STATIC=1` makes it build
##   its own copy, so the executable depends on no zlib at run time.
## * SQLite, from `libsqlite3-sys`'s bundled amalgamation (rusqlite's
##   `bundled` feature, set upstream).
##
## The result needs only the C library at run time, like upstream's own
## release builds, which bundle the same three libraries. nixpkgs links
## its system libgit2 and zlib instead.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/gi/git-branchless/package.nix` (0.11.1 from the
## GitHub tag; pkg-config, with libgit2, zlib, ncurses, openssl and sqlite
## as build inputs, of which openssl and sqlite go unused with this lock;
## no patches, no feature flags; tests off; man pages generated after the
## install with `git-branchless install-man-pages`). This recipe does not
## generate the man pages: `git branchless --help` carries the same text.
## Spack does not package it.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitBranchlessVersion* = "0.11.1"
  GitBranchlessCrateUrl* =
    "https://static.crates.io/crates/git-branchless/git-branchless-" &
      GitBranchlessVersion & ".crate"
  GitBranchlessCrateSha256* =
    "9f7a4d9b71c51fa7f818c1ee97f5610355dfd70fc5b4700eaca5ffba8d113ee8"
  GitBranchlessEnv* = @[
    # Build libgit2 from the copy in libgit2-sys, never a host libgit2.
    ("LIBGIT2_NO_PKG_CONFIG", "1"),
    # Build zlib from the copy in libz-sys and link it statically.
    ("LIBZ_SYS_STATIC", "1"),
  ]

package gitBranchlessSource:
  versions:
    "0.11.1":
      sourceRevision = "v" & GitBranchlessVersion
      sourceUrl = GitBranchlessCrateUrl
      sourceRepository = "https://github.com/arxanas/git-branchless.git"

  fetch:
    url: GitBranchlessCrateUrl
    sha256: GitBranchlessCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain. `rust-version = "1.86"`.
    "cargo >=1.86"
    "rustc >=1.86"
    when not defined(windows):
      # libgit2, zlib and SQLite compile through the `cc` crate. On the msvc
      # target `cc` resolves `cl.exe` from the ambient MSVC environment, as
      # in the taplo recipe; elsewhere it runs this compiler...
      "gcc >=11"
      # ...and archives each library with `ar`.
      "binutils"

  config:
    discard

  executable `git-branchless`:
    discard

  build:
    setCurrentOwningPackageOverride("gitBranchlessSource")
    try:
      let pkg = cargo_package(extraEnv = GitBranchlessEnv)
      discard pkg.executable("git-branchless")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # Every subcommand works on a git repository, and fetching, pushing
    # and the hooks it installs go through the `git` command.
    "git"
