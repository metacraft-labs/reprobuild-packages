## cpuid built from its upstream release source.
##
## cpuid dumps what the CPUID instruction reports for each x86 CPU and decodes
## the exact model, cache and feature details. Its companion
## `cpuinfo2cpuid` is a Perl script that rebuilds a raw dump from
## `/proc/cpuinfo`. The program executes CPUID directly, so it builds and runs
## on x86 only.
##
## Version 20260503 is the latest upstream release. Upstream publishes no
## checksums. The SHA-256 below is of the source tarball downloaded for this
## recipe; Nixpkgs and Debian (cpuid_20260503-1) record the same digest.
##
## Build status: built in the cloud sandbox (V2); `cpuid -1` ran.
##
## Prior art: Nixpkgs `pkgs/by-name/cp/cpuid/package.nix` at
## c96e97a94b23cbc6535fa60c6c2cd363ceb1246f. Spack has no cpuid package
## (spack-packages 6421b5b7866b8e356568a1fa2b7f83634cb27cb6). Neither exposes
## a build option to mirror. As in Nixpkgs, perl is a build dependency (for
## `pod2man`) and a runtime one (for `cpuinfo2cpuid`), and the build keeps
## upstream's compiler flags. Where it differs from Nixpkgs:
##
## * It keeps upstream's `/usr` install paths. Nixpkgs strips `/usr/` from
##   the Makefile so the files land under the store path.
## * It passes `INSTALL_STRIP=`, as Debian does, so `make install` does not
##   strip the program and the install mirror handles stripping.
## * It passes `CC=gcc`, the declared compiler.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CpuidVersion* = "20260503"
  CpuidSourceUrl* =
    "https://www.etallen.com/cpuid/cpuid-" & CpuidVersion & ".src.tar.gz"
  CpuidSourceHash* =
    "8ee10fb48d4aa20c484a75d6852883710286ed2975c314bda6d0b0383908cbfe"
  CpuidSourceRepository* = "https://www.etallen.com/cpuid.html"
    ## Upstream has no public version control; releases are tarballs.
  CpuidMakeVars* = [
    "CC=gcc",
    "INSTALL_STRIP=",
  ]
  CpuidNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "perl",
    "gzip",
  ]
  CpuidRuntimeDeps* = [
    "perl",
  ]

package cpuidSource:
  versions:
    "20260503":
      sourceRevision = CpuidVersion
      sourceUrl = CpuidSourceUrl
      sourceRepository = CpuidSourceRepository

  fetch:
    url: CpuidSourceUrl
    sha256: CpuidSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The default target runs `pod2man` on `cpuinfo2cpuid`.
    "perl"
    ## The default target compresses both manual pages.
    "gzip"

  config:
    discard

  executable cpuid:
    ## `/usr/bin/cpuid`, with `cpuinfo2cpuid` and both manual pages.
    discard

  build:
    setCurrentOwningPackageOverride("cpuidSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @CpuidMakeVars,
        skipConfigure = true)
      discard pkg.executable("cpuid")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `cpuinfo2cpuid` is a Perl script.
    "perl"
