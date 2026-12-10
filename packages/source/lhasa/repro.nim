## lhasa built from its upstream release tarball.
##
## Lhasa is a free replacement for the Unix LHA tool: the `lha` command lists,
## tests and extracts `.lzh` (LHA / LHarc) and `.lzs` (LArc) archives, and the
## `liblhasa` library behind it decodes them for other programs. It does not
## create archives.
##
## Source: `lhasa-0.6.0.tar.gz` from upstream's site, soulsphere.org, the URL
## nixpkgs fetches. The GitHub release of v0.6.0 attaches the same bytes. Its
## SHA-256 is of the bytes downloaded from both URLs (2026-12-10); upstream
## publishes a PGP signature, not a checksum. nixpkgs records the same digest.
##
## Built in the cloud sandbox (V2): `repro build packages/source/lhasa
## --tool-provisioning=path`, then `lha` (its usage banner names v0.6.0),
## `pkg-config --modversion liblhasa`, and the extraction of one of upstream's
## own test archives.
##
## Prior art: nixpkgs `pkgs/by-name/lh/lhasa/package.nix` (0.6.0) runs the
## default configure with no flags, as this recipe does. Its only configure
## switches, `--enable-coverage` and `--enable-valgrind`, are for upstream's
## test suite. Spack has no lhasa package. So there is no option to offer.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LhasaVersion* = "0.6.0"
  LhasaSourceUrl* =
    "https://soulsphere.org/projects/lhasa/lhasa-" & LhasaVersion & ".tar.gz"
  LhasaSourceHash* =
    "9840154367f73e9d9c3196f944a121ab4d398d84e921c8fe8fca8a931274aed7"
  LhasaSourceRepository* = "https://github.com/fragglet/lhasa"
  LhasaConfigureOptions*: seq[string] = @[]

package lhasaSource:
  versions:
    "0.6.0":
      sourceRevision = "v" & LhasaVersion
      sourceUrl = LhasaSourceUrl
      sourceRepository = LhasaSourceRepository

  fetch:
    url: LhasaSourceUrl
    sha256: LhasaSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## Run by the generated configure and libtool.
    "awk"
    "sed"
    "grep"
    "cmp"
    "diff"
    ## The install mirror points `lha` at the `liblhasa` beside it.
    "patchelf"

  config:
    discard

  executable lha:
    ## `bin/lha` and its manual page.
    discard

  library liblhasa:
    ## `liblhasa.so`, `include/liblhasa-0.6.0/` and `liblhasa.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("lhasaSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src", configureOptions = LhasaConfigureOptions)
      discard pkg.executable("lha")
      discard pkg.library("liblhasa")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
