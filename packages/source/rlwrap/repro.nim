## rlwrap built from the upstream 0.48 release tarball.
##
## rlwrap runs a command under a pseudo-terminal and gives its input GNU
## readline line editing, history and completion, for REPLs that have none.
##
## ## Source and digest
##
## The release asset `rlwrap-0.48.tar.gz` from the GitHub release (it
## carries a generated `configure`; the tag archive does not). Upstream
## publishes no checksum for it, so the SHA-256 below was computed over
## bytes downloaded for this recipe.
##
## Build status: not built. Its readline and ncurses dependencies did not build
## in the cloud sandbox, so no V2 build of this recipe was reached.
##
## ## Build shape
##
## Autotools from the release tarball. Nixpkgs builds the git tag with
## `autoreconfHook` and links libptytty; Spack builds the tarball against
## readline only. This recipe follows Spack: libptytty is not in this catalog,
## and `--without-libptytty` selects the pty code rlwrap bundles
## (`src/ptytty.c`), which is the same code libptytty grew out of. rlwrap's
## configure otherwise stops when libptytty is missing.
##
## readline (4.2 or later) is the line editor; rlwrap also calls `tgetent`,
## which configure finds in ncurses' `libtinfow`.
##
## The installed filters and completions live under `share/rlwrap`, whose
## absolute path is compiled in (`RLWRAP_FILTERDIR` overrides it for filters).
## The filters are optional Perl and Python scripts; neither is needed to run
## rlwrap itself, so neither is a runtime dependency.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RlwrapVersion* = "0.48"
  RlwrapSourceUrl* =
    "https://github.com/hanslub42/rlwrap/releases/download/v" & RlwrapVersion &
      "/rlwrap-" & RlwrapVersion & ".tar.gz"
  RlwrapSourceSha256* =
    "cdf69074a216a8284574dddd145dd046c904ad5330a616e0eed53c9043f2ecbc"
  RlwrapSourceRepository* = "https://github.com/hanslub42/rlwrap"
  RlwrapConfigureOptions* = [
    "--without-libptytty",
    "--disable-dependency-tracking",
  ]
  RlwrapNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "awk",
    "sed",
    "grep",
    "diff",
  ]
  RlwrapBuildDeps* = [
    "readline >=4.2",
    "ncurses >=6.0",
  ]

package rlwrapSource:
  versions:
    "0.48":
      sourceRevision = "v" & RlwrapVersion
      sourceUrl = RlwrapSourceUrl
      sourceRepository = RlwrapSourceRepository

  fetch:
    url: RlwrapSourceUrl
    sha256: RlwrapSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The configure script and config.status run these, and path-mode
    ## edges see only declared tools.
    "awk"
    "sed"
    "grep"
    "diff"

  buildDeps:
    "readline >=4.2"
    ## `tgetent`, from libtinfow.
    "ncurses >=6.0"

  config:
    discard

  executable rlwrap:
    discard

  build:
    setCurrentOwningPackageOverride("rlwrapSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @RlwrapConfigureOptions)
      discard pkg.executable("rlwrap")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "readline >=4.2"
    "ncurses >=6.0"
