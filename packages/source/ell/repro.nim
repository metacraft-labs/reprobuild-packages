## ell, the Embedded Linux Library, from its kernel.org release tarball.
##
## ell is the small C utility library that iwd and BlueZ's mesh daemon are
## built on: main loop, D-Bus, netlink, genl, TLS, key and certificate
## handling over the kernel crypto API. iwd 3.12 needs ell 0.77 or later and
## BlueZ 5.88 needs 0.39 or later when they link an external ell, as both
## recipes here do.
##
## Digest: the SHA-256 is the one in kernel.org's signed `sha256sums.asc` for
## `pub/linux/libs/ell/` (the signature checks against the kernel.org
## checksum autosigner key). The bytes downloaded for this recipe match it.
##
## Build status: not built. The recipe is checked by its contract tests with
## a bare `nim` only; the first build runs at landing.
##
## Prior art: Nixpkgs `pkgs/by-name/el/ell/package.nix` builds the same
## release with no configure flags and runs the unit tests. Spack has no ell
## package. This recipe turns off the unit tests, the tools and the examples
## (`--disable-tests --disable-tools --disable-examples`): none of them is
## installed and the recipe does not run checks, so building them only costs
## time. The release tarball ships a generated `configure`, so nothing is
## regenerated and no autoreconf is needed, unlike Nixpkgs, which builds from
## git.
##
## Configurables: none. Nixpkgs exposes no override arguments for ell.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  EllVersion* = "0.83"
  EllSourceUrl* =
    "https://www.kernel.org/pub/linux/libs/ell/ell-" & EllVersion & ".tar.xz"
  EllSourceHash* =
    "39a562f5ab2768e69da1ffbb1f98a8eb3483baffc7d2ef6adc3705e4fd4e53fb"
  EllSourceRepository* = "https://git.kernel.org/pub/scm/libs/ell/ell.git"
  EllConfigureOptions* = [
    "--disable-tests",
    "--disable-tools",
    "--disable-examples",
  ]
  EllNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
  ]

package ellSource:
  versions:
    "0.83":
      sourceRevision = EllVersion
      sourceUrl = EllSourceUrl
      sourceRepository = EllSourceRepository

  fetch:
    url: EllSourceUrl
    sha256: EllSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The release `configure` and `config.status` run awk, cmp and diff.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"

  config:
    discard

  library libEll:
    ## `libell.so.0`, its headers under `include/ell` and `ell.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("ellSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @EllConfigureOptions)
      discard pkg.library("libEll")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
