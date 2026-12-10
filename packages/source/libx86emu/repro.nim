## libx86emu built from its upstream tagged source.
##
## libx86emu emulates x86 real-mode code. hwinfo links it to run the video
## BIOS when it probes VESA modes and monitors on x86.
##
## Version 3.7 is the latest upstream tag. Upstream publishes tags only, with
## no release assets or checksums, so the fetch pins the tag's commit and
## checks a `git archive` of it. The SHA-256 below was computed from a fetch
## of that commit made for this recipe; git 2.43.0 and git 2.53.0 write the
## same bytes. Debian's `libx86emu_3.7.orig.tar.gz` holds the same files.
##
## Build status: not built.
##
## Prior art: Nixpkgs `pkgs/by-name/li/libx86emu/package.nix` at
## c96e97a94b23cbc6535fa60c6c2cd363ceb1246f. Spack has no libx86emu package
## (spack-packages 6421b5b7866b8e356568a1fa2b7f83634cb27cb6). Neither exposes
## a build option to mirror. As in Nixpkgs, the recipe removes `git2log` and
## writes `VERSION`: without a git checkout upstream's Makefile cannot
## compute the version, and `git2log` would read the git repository that
## holds this recipe instead. Where it differs from Nixpkgs:
##
## * It keeps upstream's `/usr` prefix and sets `LIBDIR=/usr/lib`, the
##   catalog layout, instead of Nixpkgs' `/` prefix. Upstream would derive
##   `lib64` from `ldd /bin/sh`.
## * It drops `-Wno-implicit-function-declaration`: GCC 15 compiles 3.7
##   without that diagnostic.
## * It declares no perl: only `git2log` and the git-checkout branch of the
##   Makefile run it.
##
## The upstream Makefile has no configure step. Its default target builds
## `libx86emu.so.3.7`; `install` adds the soname links and `x86emu.h`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Libx86emuVersion* = "3.7"
  Libx86emuCommit* = "ce81129c57fdfbf690bebc210a8db97d926cc5e7"
    ## The commit the `3.7` tag names.
  Libx86emuTreeId* = "4bba06532a2a251655740af860cf157597c42856"
    ## `git rev-parse <commit>^{tree}`. The archive's bytes also depend on
    ## git's tar writer, so check a digest mismatch after a git upgrade
    ## against this tree first.
  Libx86emuSourceRepository* = "https://github.com/wfeldt/libx86emu"
  Libx86emuArchiveSha256* =
    "defbca3ec89ae5f66538b4a500026a455e7586b3f433160f5a7a61c0525ece28"
    ## `git archive --format=tar <commit> | sha256sum`.
  Libx86emuSourcePatches* = [
    "rm -f ./src/git2log",
    "printf '%s\\n' " & Libx86emuVersion & " > ./src/VERSION",
  ]
  Libx86emuMakeVars* = [
    "LIBDIR=/usr/lib",
  ]
  Libx86emuNativeBuildDeps* = [
    "make",
    "gcc >=11",
  ]

package libx86emuSource:
  versions:
    "3.7":
      sourceRevision = Libx86emuCommit
      sourceUrl = Libx86emuSourceRepository
      sourceRepository = Libx86emuSourceRepository

  fetch:
    gitUrl: Libx86emuSourceRepository
    gitRevision: Libx86emuCommit
    sha256: Libx86emuArchiveSha256
    # `git archive` has no top-level directory to strip.
    extractStrip: 0

  nativeBuildDeps:
    ## The Makefile hard-codes `CC = gcc`.
    "make"
    "gcc >=11"

  config:
    discard

  library libX86emu:
    ## `libx86emu.so.3` and `x86emu.h`.
    discard

  build:
    setCurrentOwningPackageOverride("libx86emuSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @Libx86emuMakeVars,
        skipConfigure = true,
        srcPatches = @Libx86emuSourcePatches)
      discard pkg.library("libX86emu")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
