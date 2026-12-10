## Source-from-tarball GNU gperf recipe.
##
## GNU gperf generates perfect hash functions as C or C++ source.
## fontconfig, eudev, systemd, kcodecs, libseccomp and the xcb-util family
## run it at build time. This recipe realizes the ``gperf`` interface owned
## by reprobuild's standard library (which also offers it through Nix); it
## does not redefine that interface.
##
## ## Source and digest
##
## GNU gperf 3.3, the latest stable release on ftp.gnu.org. The SHA-256
## below was computed over bytes downloaded from ftp.gnu.org, after the
## detached upstream signature (``gperf-3.3.tar.gz.sig``) verified against
## the GNU keyring. It equals the digest Nixpkgs (``pkgs/by-name/gp/gperf``)
## and Spack (``gperf/package.py``) pin for the same archive.
##
## Build status: not built.
##
## ## Build shape and options
##
## Plain autotools, C++ only, no library dependencies. Nixpkgs passes no
## flags and Spack only works around a oneAPI compiler bug, so there is
## nothing to mirror; Spack's ``register.patch`` applies to 3.1 and older.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GperfVersion* = "3.3"
  GperfUrl* = "https://ftp.gnu.org/gnu/gperf/gperf-3.3.tar.gz"
  GperfSha256* =
    "fd87e0aba7e43ae054837afd6cd4db03a3f2693deb3619085e6ed9d8d9604ad8"

package gperfSource:
  versions:
    "3.3":
      sourceRevision = "v3.3"
      sourceUrl = "https://ftp.gnu.org/gnu/gperf/gperf-3.3.tar.gz"
      sourceRepository = "https://git.savannah.gnu.org/git/gperf.git"

  fetch:
    url: "https://ftp.gnu.org/gnu/gperf/gperf-3.3.tar.gz"
    sha256: "fd87e0aba7e43ae054837afd6cd4db03a3f2693deb3619085e6ed9d8d9604ad8"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## gperf is written in C++; the gcc toolchain supplies g++.
    "gcc >=11"

  config:
    discard

  executable gperf:
    ## ``bin/gperf``, the perfect hash function generator.
    discard

  build:
    setCurrentOwningPackageOverride("gperfSource")
    try:
      let pkg = autotools_package(srcDir = "./src")
      discard pkg.executable("gperf")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
