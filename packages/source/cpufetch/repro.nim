## cpufetch built from its upstream tagged source.
##
## cpufetch prints a short summary of the CPU (vendor logo, microarchitecture,
## cores, caches, frequency and peak performance) in the style of neofetch.
##
## Version 1.07 is the latest upstream release (tag `v1.07`). Upstream
## publishes no checksums. The fetch takes GitHub's archive of the tag from
## Fedora's lookaside cache, which keeps every source Fedora has packaged at
## a URL that names the file's SHA-512. The SHA-256 below was computed from
## that download. Its SHA-512 is the one in Fedora's `sources` file for
## cpufetch 1.07, its SHA-256 and size are the ones Debian records for
## `cpufetch_1.07.orig.tar.gz`, and it unpacks to the tagged commit's tree.
##
## Build status: built in the cloud sandbox (V2); `cpufetch` ran.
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
  CpufetchTag* = "v" & CpufetchVersion
  CpufetchSourceRepository* = "https://github.com/Dr-Noob/cpufetch"
  CpufetchSourceSha512* =
    "c89caa65127158ce8e22cb0b5e5148d65bafc32b47b254068cd17c7b8fa402f2" &
      "22b1f755b75053b76c69a8b9d4266c4f9ca7a67fab19a1a30d7cdc03400846ba"
    ## Fedora's record of GitHub's `cpufetch-v1.07.tar.gz`.
  CpufetchSourceUrl* =
    "https://src.fedoraproject.org/repo/pkgs/rpms/cpufetch/cpufetch-" &
      CpufetchTag & ".tar.gz/sha512/" & CpufetchSourceSha512 &
      "/cpufetch-" & CpufetchTag & ".tar.gz"
  CpufetchSourceHash* =
    "dc3ec8f9c9d41d8434702a778cc150b196d5d178fd768a964f57d22f268a2c17"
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
      sourceRevision = CpufetchTag
      sourceUrl = CpufetchSourceUrl
      sourceRepository = CpufetchSourceRepository

  fetch:
    url: CpufetchSourceUrl
    sha256: CpufetchSourceHash
    extractStrip: 1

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
