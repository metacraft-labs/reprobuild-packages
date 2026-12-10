## libx86emu built from its upstream tagged source.
##
## libx86emu emulates x86 real-mode code. hwinfo links it to run the video
## BIOS when it probes VESA modes and monitors on x86.
##
## Version 3.7 is the latest upstream tag. Upstream publishes tags only, with
## no release assets or checksums. The fetch takes GitHub's archive of the
## tag from Fedora's lookaside cache, which keeps every source Fedora has
## packaged at a URL that names the file's SHA-512. The SHA-256 below was
## computed from that download. Its SHA-512 is the one in Fedora's `sources`
## file for libx86emu 3.7, its SHA-256 and size are the ones Debian records
## for `libx86emu_3.7.orig.tar.gz`, and it unpacks to the tagged commit's
## tree.
##
## Build status: built in the cloud sandbox (V2); the hwinfo build links it.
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
  Libx86emuSourceRepository* = "https://github.com/wfeldt/libx86emu"
  Libx86emuSourceSha512* =
    "e93db0f32d9e83f7f5f87753f1afb70add90bc033bc71e92fbe551608153a8ae" &
      "7f1fe5c2900523445cb473ea7c1e26a8296f11a8cf248a816f3c5bf450a7b99c"
    ## Fedora's record of GitHub's `libx86emu-3.7.tar.gz`.
  Libx86emuSourceUrl* =
    "https://src.fedoraproject.org/repo/pkgs/rpms/libx86emu/libx86emu-" &
      Libx86emuVersion & ".tar.gz/sha512/" & Libx86emuSourceSha512 &
      "/libx86emu-" & Libx86emuVersion & ".tar.gz"
  Libx86emuSourceHash* =
    "03754aede79530baa0e862e1aad5527e9c1bd3371736b1ab5a2bc769e4a3d680"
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
      sourceRevision = Libx86emuVersion
      sourceUrl = Libx86emuSourceUrl
      sourceRepository = Libx86emuSourceRepository

  fetch:
    url: Libx86emuSourceUrl
    sha256: Libx86emuSourceHash
    extractStrip: 1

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
