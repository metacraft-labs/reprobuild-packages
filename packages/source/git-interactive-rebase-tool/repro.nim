## `git-interactive-rebase-tool` from source: the `interactive-rebase-tool`
## command.
##
## A terminal editor for git's interactive-rebase todo list. git runs it
## as its sequence editor (`git config sequence.editor
## interactive-rebase-tool`); it reads the repository through libgit2 and
## does not run the `git` executable itself, so git is what calls it rather
## than a dependency of it.
##
## ## Provenance
##
## 2.4.1, the latest release (tag `2.4.1`, published to crates.io on
## 2024-06-27). Upstream's rolling `latest` tag is an unreleased nightly,
## not a release. The source is the crates.io `.crate`. Its SHA-256 is the
## `cksum` that crates.io's index publishes for 2.4.1, and the bytes
## downloaded on 2026-12-10 hash to the same value. Built in the cloud
## sandbox (V2) on 2026-12-10: a path-mode build with the host's cargo and
## rustc 1.97.0 and GCC 15.2.0, whose `interactive-rebase-tool --version`
## printed `interactive-rebase-tool 2.4.1 (2024-06-27)`. The executable
## needs only libc and libgcc_s; libgit2 1.7.2 and zlib 1.3.1 are compiled
## in.
##
## ## libgit2 and zlib: the bundled copies
##
## The crate has no default features (its `zlib-ng-compat` would add
## zlib-ng and a cmake build). It locks git2 0.18.3 with libgit2-sys 0.16.2,
## whose build script links a system libgit2 found through pkg-config only
## if it is 1.7.x, and otherwise compiles the libgit2 1.7.2 it bundles;
## libz-sys likewise falls back from a system zlib to its bundled 1.3.1.
## This recipe takes the bundled copies every time: `LIBGIT2_NO_PKG_CONFIG`
## skips the libgit2 probe and `LIBZ_SYS_STATIC` the zlib one, so both are
## compiled with the catalog's gcc and linked statically, and the
## executable needs nothing beyond libc. Without the zlib switch, a zlib
## that pkg-config finds outside the default include path would leave the
## bundled libgit2 without `zlib.h`. No SSH or HTTPS transport is built
## (the crate turns off git2's defaults), so there is no libssh2 and no
## OpenSSL.
##
## Nixpkgs (`pkgs/by-name/gi/git-interactive-rebase-tool`) links its
## system libgit2 instead. That libgit2 is newer than the 1.7 range this
## release accepts, so Nixpkgs applies upstream commit 4f04527a, which
## moves the lock to git2 0.20 and libgit2-sys 0.18 (libgit2 1.9); the
## commit is in no release. This recipe links no system libgit2, so the
## reason for that patch does not arise: it builds the release as
## published, with the libgit2 1.7.2 the release bundles. Spack has no
## package.
##
## ## The version stamp
##
## `build.rs` puts `git rev-parse HEAD` of whatever repository encloses the
## build, and the build date, into `--version`. The cargo steps run with
## `GIT_DIR` pointing at no repository, so no commit hash is stamped, and
## with `SOURCE_DATE_EPOCH` set to the release commit's time, so the date
## is the release's, not the build's: the command reports
## `interactive-rebase-tool 2.4.1 (2024-06-27)`. It prints that on stderr.
##
## ## What is not built
##
## The man page: `src/interactive-rebase-tool.1` is in the git tag but not
## in the published crate.
##
## ## The closure
##
## `cargo-vendor.manifest` pins the 140 crates of the crate's own
## `Cargo.lock`, generated with
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/git-interactive-rebase-tool/cargo-vendor.manifest
##
## Cargo resolves the whole lock whatever the features, so the libssh2,
## OpenSSL and cmake crates are vendored although none of them is
## compiled. The lock pins crossbeam-channel 0.5.13, which crates.io has
## since yanked (RUSTSEC-2025-0024, fixed in 0.5.15); `--locked` builds
## accept a yanked version the lock already names, and moving off it means
## changing the lock.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitInteractiveRebaseToolVersion* = "2.4.1"
  GitInteractiveRebaseToolCrateUrl* =
    "https://static.crates.io/crates/git-interactive-rebase-tool/" &
    "git-interactive-rebase-tool-" & GitInteractiveRebaseToolVersion &
    ".crate"
  GitInteractiveRebaseToolCrateSha256* =
    "618a38baf452fbe29499f4236bc0f3120c613171fb926429cd4c1fe4fed40cf9"
  GitInteractiveRebaseToolSourceDateEpoch* = "1719451120"
    ## The commit time of tag `2.4.1` (2024-06-26T21:18:40-04:00).
    ## `build.rs` parses it as an integer and panics on anything else.
  GitInteractiveRebaseToolEnv* = @[
    ("GIT_DIR", "/dev/null"),
    ("SOURCE_DATE_EPOCH", GitInteractiveRebaseToolSourceDateEpoch),
    ("LIBGIT2_NO_PKG_CONFIG", "1"),
    ("LIBZ_SYS_STATIC", "1"),
  ]
    ## The version stamp (no enclosing repository's hash, the release's
    ## date) and the bundled libgit2 and zlib (see the header).

package gitInteractiveRebaseToolSource:
  versions:
    "2.4.1":
      sourceRevision = GitInteractiveRebaseToolVersion
      sourceUrl = GitInteractiveRebaseToolCrateUrl
      sourceRepository =
        "https://github.com/MitMaro/git-interactive-rebase-tool.git"

  fetch:
    url: GitInteractiveRebaseToolCrateUrl
    sha256: GitInteractiveRebaseToolCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain. The crate declares no rust-version.
    "cargo >=1.92"
    "rustc >=1.92"
    when not defined(windows):
      # libgit2-sys and libz-sys compile the bundled libgit2 and zlib with
      # `cc` and archive them with `ar`, and rustc links the executable
      # through `cc` from PATH on gnu and darwin targets. On the msvc target
      # both come from the ambient MSVC environment.
      "gcc >=11"

  config:
    discard

  executable `interactive-rebase-tool`:
    discard

  build:
    setCurrentOwningPackageOverride("gitInteractiveRebaseToolSource")
    try:
      let pkg = cargo_package(extraEnv = GitInteractiveRebaseToolEnv)
      discard pkg.executable("interactive-rebase-tool")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
