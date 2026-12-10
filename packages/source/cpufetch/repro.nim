## cpufetch built from its upstream tagged source.
##
## cpufetch prints a short summary of the CPU (vendor logo, microarchitecture,
## cores, caches, frequency and peak performance) in the style of neofetch.
##
## Version 1.07 is the latest upstream release (tag `v1.07`). Upstream
## publishes no checksums, so the fetch pins the tag's commit and checks a
## `git archive` of it. The SHA-256 below was computed from a fetch of that
## commit made for this recipe; git 2.43.0 and git 2.53.0 write the same
## bytes. Debian's `cpufetch_1.07.orig.tar.gz` holds the same files.
##
## Build status: not built.
##
## Prior art: Nixpkgs `pkgs/by-name/cp/cpufetch/package.nix` at
## c96e97a94b23cbc6535fa60c6c2cd363ceb1246f. Spack has no cpufetch package
## (spack-packages 6421b5b7866b8e356568a1fa2b7f83634cb27cb6). Neither exposes
## a build option to mirror. Where it differs from Nixpkgs:
##
## * It replaces the Makefile's `git describe` with the empty version that a
##   build outside a git checkout gets, so the program reports `1.07`. The
##   build directory sits inside the git repository that holds this recipe,
##   and make runs `git describe` even when `GIT_VERSION` is set on its
##   command line. Nixpkgs builds outside any git repository.
## * It runs upstream's `make install`, which also installs the licence.
##   Nixpkgs installs the program and manual page by hand.
## * It does not carry Nixpkgs' fix to `src/ppc/udev.c`, which is compiled
##   only for PowerPC, or its Darwin patch.
## * It passes `CC=gcc`, the declared compiler.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CpufetchVersion* = "1.07"
  CpufetchCommit* = "284faf84c3658d0131e0f3784c0dbe05e6ec0ce1"
    ## The commit the `v1.07` tag names.
  CpufetchTreeId* = "ebccd7c2132a9a6edbc43a9f2d1c8baf4cfc86e8"
    ## `git rev-parse <commit>^{tree}`. The archive's bytes also depend on
    ## git's tar writer, so check a digest mismatch after a git upgrade
    ## against this tree first.
  CpufetchSourceRepository* = "https://github.com/Dr-Noob/cpufetch"
  CpufetchArchiveSha256* =
    "aa5f9e3def8698d1ad65f924eda9457bf28d94dddfd24714fcfa0028e119b384"
    ## `git archive --format=tar <commit> | sha256sum`.
  CpufetchSourcePatches* = [
    "sed -i 's/^\\tGIT_VERSION := \"$(shell git describe [^)]*)\"$/" &
      "\\tGIT_VERSION := \"\"/' ./src/Makefile",
    "test \"$(grep -c 'git describe' ./src/Makefile)\" = 0",
  ]
  CpufetchMakeVars* = [
    "CC=gcc",
  ]
  CpufetchNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
    "grep",
  ]

package cpufetchSource:
  versions:
    "1.07":
      sourceRevision = CpufetchCommit
      sourceUrl = CpufetchSourceRepository
      sourceRepository = CpufetchSourceRepository

  fetch:
    gitUrl: CpufetchSourceRepository
    gitRevision: CpufetchCommit
    sha256: CpufetchArchiveSha256
    # `git archive` has no top-level directory to strip.
    extractStrip: 0

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The source preparation step edits the Makefile with sed and checks
    ## the edit with grep.
    "sed"
    "grep"

  config:
    discard

  executable cpufetch:
    ## `/usr/bin/cpufetch` and its manual page.
    discard

  build:
    setCurrentOwningPackageOverride("cpufetchSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @CpufetchMakeVars,
        skipConfigure = true,
        srcPatches = @CpufetchSourcePatches)
      discard pkg.executable("cpufetch")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
