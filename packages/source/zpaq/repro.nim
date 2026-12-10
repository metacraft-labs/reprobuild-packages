## zpaq built from its upstream release.
##
## zpaq is a journaling, deduplicating archiver for incremental backups: an
## archive keeps every version of every file it was given, and any earlier
## state can be listed or extracted again. The build gives the `zpaq` command
## and its manual page.
##
## Source: `zpaq715.zip`, the 7.15 release from upstream's page at
## mattmahoney.net, the last release of zpaq. Upstream publishes no checksum;
## the SHA-256 is of the bytes downloaded from that URL (2026-12-10). The zip
## holds the sources, upstream's Makefile, the POD manual and two Windows
## executables; the fetch keeps it whole (`dataFile`), the first step
## unpacks it with Python's `zipfile` and deletes the two `.exe` files, and
## upstream's Makefile does the rest with no configure step.
##
## Built in the cloud sandbox (V2): `repro build packages/source/zpaq
## --tool-provisioning=path`, then `zpaq` (its banner names v7.15) and an
## add / extract round trip.
##
## Prior art: nixpkgs `pkgs/by-name/zp/zpaq/package.nix` (7.15, from the
## same release's GitHub tag, whose Makefile is identical) asks for
## `CXXFLAGS=-O3 -DNDEBUG` and `CPPFLAGS=-Dunix`, plus `-DNOJIT` off x86, and
## needs perl for `pod2man`. It sets them in the environment, where the
## Makefile's own `CXXFLAGS=-O3 -march=native` wins; its compiler wrapper
## drops `-march=native`. This recipe passes the same flags as make
## variables, which do override the Makefile, so the executable is not tied
## to CPUs like the build host's. Spack has no zpaq package. Neither offers
## an option, so this recipe declares none.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ZpaqVersion* = "7.15"
  ZpaqSourceUrl* = "https://mattmahoney.net/dc/zpaq715.zip"
  ZpaqSourceHash* =
    "e85ec2529eb0ba22ceaeabd461e55357ef099b80f61c14f377b429ea3d49d418"
  ZpaqSourceRepository* = "https://github.com/zpaq/zpaq"
  ZpaqUnpack* = [
    "python3 -m zipfile -e ./src/source ./src",
    "rm -f ./src/zpaq.exe ./src/zpaq64.exe",
  ]

proc zpaqMakeVars*(): seq[string] =
  ## Make variables for upstream's Makefile, as nixpkgs sets them.
  result = @["PREFIX=/usr", "CXXFLAGS=-O3 -DNDEBUG"]
  when not (defined(amd64) or defined(i386)):
    # libzpaq's JIT emits x86 code. A command-line CPPFLAGS replaces the
    # Makefile's `CPPFLAGS+=-Dunix`, so -Dunix is repeated here.
    result.add("CPPFLAGS=-Dunix -DNOJIT")

package zpaqSource:
  versions:
    "7.15":
      sourceRevision = ZpaqVersion
      sourceUrl = ZpaqSourceUrl
      sourceRepository = ZpaqSourceRepository

  fetch:
    url: ZpaqSourceUrl
    sha256: ZpaqSourceHash
    dataFile: true

  nativeBuildDeps:
    "make"
    ## `g++` for zpaq.cpp and libzpaq.cpp.
    "gcc >=11"
    ## Unpacks the release zip (`python3 -m zipfile`).
    "python3 >=3.8"
    ## `pod2man` writes `zpaq.1` from `zpaq.pod`.
    "perl"

  config:
    discard

  executable zpaq:
    ## `bin/zpaq` and `share/man/man1/zpaq.1`.
    discard

  build:
    setCurrentOwningPackageOverride("zpaqSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = zpaqMakeVars(),
        skipConfigure = true,
        srcPatches = @ZpaqUnpack)
      discard pkg.executable("zpaq")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
