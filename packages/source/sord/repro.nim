## Sord, the in-memory RDF quad store, from the upstream release.
##
## Sord indexes the statements serd parses. sratom and lilv keep LV2 plugin
## descriptions in it. `sordi` loads and re-serialises RDF, and
## `sord_validate` checks data against the vocabularies it uses.
##
## Source: the release tarball on download.drobilla.net. Upstream publishes
## only a detached OpenPGP signature beside it, no checksum file, so the
## SHA-256 below was computed over the bytes downloaded from that URL.
## nixpkgs fetches the git tag instead, so its hash is over a different
## object and cannot be compared.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64, with Meson from its release-tarball realization.
##
## The version matrix is sord's own `meson.build` minimum: zix 0.4.0 and
## serd 0.30.10. Like nixpkgs (`pkgs/by-name/so/sord`), the recipe builds
## against PCRE2, which `sord_validate` needs; Meson skips that one tool
## when PCRE2 is missing. The docs (doxygen) and tests are off; nixpkgs
## builds both. Spack has no sord package.
##
## Configurable, with nixpkgs' default:
##
## - `tools` (default on): `sordi`, `sord_validate` and their man pages.
##   Off, Meson builds no tool and the recipe harvests none. PCRE2 stays a
##   declared dependency either way: the catalog has no way yet to make a
##   dependency follow a configurable.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SordVersion* = "0.16.22"
  SordSourceUrl* =
    "https://download.drobilla.net/sord-" & SordVersion & ".tar.xz"
  SordSourceHash* =
    "bb23b34b216579136795d518cffa73d91cf205594ce9accebfd408afb839173f"
  SordSourceRepository* = "https://gitlab.com/drobilla/sord"
  SordConfigureOptions* = [
    "docs=disabled",
    "tests=disabled",
  ]
  SordToolsConfigKey* = "package.sordSource.tools"
  SordNativeBuildDeps* = [
    "meson >=0.56",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
    "python3",
  ]
  SordBuildDeps* = [
    "zix >=0.4.0",
    "serd >=0.30.10",
    "pcre2 >=10",
  ]

func sordMesonOptions*(tools: bool): seq[string] =
  ## The Meson options for one choice of the configurables.
  result = @SordConfigureOptions
  result.add("tools=" & (if tools: "enabled" else: "disabled"))

func sordToolArtifacts*(tools: bool): seq[string] =
  ## The tool artifacts the build harvests: none when the tools are off,
  ## because Meson then installs none.
  if tools: @["sordi", "sord_validate"] else: @[]

proc sordRequestedToolArtifacts*(): seq[string] =
  ## The tool artifacts for the configurables as currently set.
  sordToolArtifacts(readConfigurable[bool](SordToolsConfigKey))

proc sordRequestedMesonOptions*(): seq[string] =
  ## The Meson options for the configurables as currently set.
  sordMesonOptions(readConfigurable[bool](SordToolsConfigKey))

package sordSource:
  versions:
    "0.16.22":
      sourceRevision = "v" & SordVersion
      sourceUrl = SordSourceUrl
      sourceRepository = SordSourceRepository

  fetch:
    url: SordSourceUrl
    sha256: SordSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.56"
    "ninja >=1.10"
    "gcc >=11"
    ## zix-0, serd-0 and libpcre2-8 are found through pkg-config.
    "pkg-config"
    ## Meson runs on it.
    "python3"

  buildDeps:
    "zix >=0.4.0"
    "serd >=0.30.10"
    ## `libpcre2-8`, for `sord_validate`'s regular-expression checks.
    "pcre2 >=10"

  config:
    ## Build `sordi` and `sord_validate` and install their man pages.
    tools: bool = true

  library libSord:
    ## `libsord-0.so.0`, `include/sord-0/sord/sord.h` (and the C++ wrapper
    ## `sordmm.hpp`) and `sord-0.pc`.
    discard

  executable sordi:
    ## Loads RDF into a model and writes it back out.
    discard

  executable sord_validate:
    ## Validates RDF data against the vocabularies it references.
    discard

  build:
    setCurrentOwningPackageOverride("sordSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = sordRequestedMesonOptions(),
        wrapMode = "nofallback")
      discard pkg.library("libSord")
      for tool in sordRequestedToolArtifacts():
        discard pkg.executable(tool)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "zix >=0.4.0"
    "serd >=0.30.10"
    "pcre2 >=10"
