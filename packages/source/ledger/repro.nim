## Ledger, the double-entry plain-text accounting tool, built from its
## upstream release tag.
##
## Source: upstream publishes v3.4.1, the latest stable release, as a tag
## with no release assets, so the fetch pins the GitHub tag archive. Its
## SHA-256 is the one Debian records for the unmodified
## `ledger_3.4.1.orig.tar.gz` in `ledger_3.4.1-3.dsc`; the bytes downloaded
## from Debian's archive match it, unpack to `ledger-3.4.1/` and name tag
## commit `d422d3cd` in their pax header. Built in the cloud sandbox
## (V2): `repro build` in path mode against the catalog's Boost, GMP, MPFR
## and readline, with the fetch pointed at Debian's copy of the same bytes
## because that sandbox could not reach GitHub's archive endpoint; the
## digest above was checked on fetch, and the result's `ledger --version`
## printed 3.4.1.
##
## Build: upstream's CMake project, as Nixpkgs (`ledger`) builds it, against
## Boost, GMP and MPFR. Spack has no ledger package. Deviations from
## Nixpkgs, each because the catalog lacks the input:
##
## * line editing links GNU readline, upstream's fallback when libedit is
##   absent; Nixpkgs uses libedit;
## * `BUILD_DOCS` stays off (upstream's default): the Texinfo manual needs
##   `makeinfo`. The `ledger.1` man page is installed either way.
##
## ICU is optional upstream and absent from Nixpkgs' build; it is disabled
## explicitly so a stray ICU cannot change the result. Upstream's configure
## step writes `doc/version.texi` into the source tree, so the source root
## is writable for that step.
##
## Options: Nixpkgs' `usePython` and `gpgmeSupport` both default to off,
## and this recipe builds with both off (`USE_PYTHON`, `USE_GPGME`). They
## are not offered as options: the catalog has no Boost.Python and no
## GPGME to build them against.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LedgerVersion* = "3.4.1"
  LedgerSourceRepository* = "https://github.com/ledger/ledger"
  LedgerSourceUrl* = LedgerSourceRepository & "/archive/refs/tags/v" &
    LedgerVersion & ".tar.gz"
  LedgerSourceHash* =
    "1cf012cdc8445cab0efc445064ef9b2d3f46ed0165dae803c40fe3d2b23fdaad"
  LedgerBuildDir* = ".repro/build/ledger"
  LedgerNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja",
    "gcc >=11",
  ]
  LedgerBuildDeps* = [
    "boost >=1.72",
    "gmp >=6.1.2",
    "mpfr >=4.0.2",
    "readline",
  ]
  LedgerCmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "BUILD_DOCS=OFF",
    "USE_PYTHON=OFF",
    "USE_GPGME=OFF",
    "CMAKE_DISABLE_FIND_PACKAGE_ICU=ON",
  ]

package ledgerSource:
  versions:
    "3.4.1":
      sourceRevision = "v" & LedgerVersion
      sourceUrl = LedgerSourceUrl
      sourceRepository = LedgerSourceRepository

  fetch:
    url: LedgerSourceUrl
    sha256: LedgerSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja"
    "gcc >=11"

  buildDeps:
    "boost >=1.72"
    "gmp >=6.1.2"
    "mpfr >=4.0.2"
    "readline"

  config:
    discard

  executable ledger:
    discard

  library libLedger:
    ## `libledger.so`, which upstream builds and installs by default
    ## (`BUILD_LIBRARY`) and the `ledger` executable links.
    discard

  build:
    setCurrentOwningPackageOverride("ledgerSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = LedgerBuildDir,
        generator = "Ninja",
        cacheVars = @LedgerCmakeOptions,
        # configure_file() writes doc/version.texi into the source tree.
        allowSourceWrites = true)
      discard pkg.executable("ledger")
      discard pkg.library("libLedger")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "boost >=1.72"
    "gmp >=6.1.2"
    "mpfr >=4.0.2"
    "readline"
