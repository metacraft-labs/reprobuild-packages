## Sratom, the LV2 atom serialisation library, from the upstream release.
##
## Sratom converts LV2 atoms to and from RDF (Turtle) through serd and sord.
## lilv links it to save and restore plugin state, so every LV2 host that
## loads plugins through lilv needs it.
##
## Source: the release tarball on download.drobilla.net. Upstream publishes
## only a detached OpenPGP signature beside it, no checksum file, so the
## SHA-256 below was computed over the bytes downloaded from that URL. It
## equals the hash nixpkgs pins for the same release.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64, with Meson from its release-tarball realization.
##
## Meson options follow nixpkgs (`pkgs/by-name/sr/sratom`): docs off (they
## need doxygen, Sphinx and a sphinxygen subproject download). Tests are
## off too: nixpkgs builds them but does not run them, and the build has no
## check step. Spack has no sratom package. Upstream has no optional
## features beyond docs and tests, so the recipe offers no configurables.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SratomVersion* = "0.6.22"
  SratomSourceUrl* =
    "https://download.drobilla.net/sratom-" & SratomVersion & ".tar.xz"
  SratomSourceHash* =
    "0209b7d0f22c96abb416722ed735b0933be47931ecff4aa4b26ded7760b4f252"
  SratomSourceRepository* = "https://gitlab.com/lv2/sratom"
  SratomConfigureOptions* = [
    "docs=disabled",
    "tests=disabled",
  ]
  SratomNativeBuildDeps* = [
    "meson >=0.56",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
    "python3",
  ]
  SratomBuildDeps* = [
    "lv2 >=1.18.4",
    "serd >=0.30.10",
    "sord >=0.16.16",
  ]

package sratomSource:
  versions:
    "0.6.22":
      sourceRevision = "v" & SratomVersion
      sourceUrl = SratomSourceUrl
      sourceRepository = SratomSourceRepository

  fetch:
    url: SratomSourceUrl
    sha256: SratomSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.56"
    "ninja >=1.10"
    "gcc >=11"
    ## lv2, serd-0 and sord-0 are found through pkg-config.
    "pkg-config"
    ## Meson runs on it.
    "python3"

  buildDeps:
    ## The LV2 atom headers, and serd/sord for the RDF model.
    "lv2 >=1.18.4"
    "serd >=0.30.10"
    "sord >=0.16.16"

  config:
    discard

  library libSratom:
    ## `libsratom-0.so.0`, `include/sratom-0/sratom/sratom.h` and
    ## `sratom-0.pc` (which requires serd-0, sord-0 and lv2).
    discard

  build:
    setCurrentOwningPackageOverride("sratomSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @SratomConfigureOptions,
        wrapMode = "nofallback")
      discard pkg.library("libSratom")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "lv2 >=1.18.4"
    "serd >=0.30.10"
    "sord >=0.16.16"
