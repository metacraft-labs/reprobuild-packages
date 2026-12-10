## Serd, the lightweight RDF syntax library, from the upstream release.
##
## Serd reads and writes Turtle, NTriples, NQuads and TriG. It is the base of
## the LV2 stack: sord stores what serd parses, and sratom and lilv read
## plugin descriptions through both. `serdi` converts and pretty-prints RDF
## files from the command line.
##
## Source: the release tarball on download.drobilla.net. Upstream publishes
## only a detached OpenPGP signature beside it, no checksum file, so the
## SHA-256 below was computed over the bytes downloaded from that URL. It
## equals the hash nixpkgs pins for the same release.
##
## Build status: not built.
##
## Serd has no library dependencies beyond libm. nixpkgs
## (`pkgs/by-name/se/serd`) passes no Meson options and builds the docs;
## this recipe turns the docs off (doxygen, Sphinx and a sphinxygen
## subproject download) and the tests too (nixpkgs does not run them). The
## `serdi.1` man page needs no tool and is kept. Spack has no serd package.
##
## Configurable, with nixpkgs' default:
##
## - `tools` (default on): `serdi` and its man page.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SerdVersion* = "0.32.10"
  SerdSourceUrl* =
    "https://download.drobilla.net/serd-" & SerdVersion & ".tar.xz"
  SerdSourceHash* =
    "b0e93b49e52f01a049475b7886ef140407115a32d3b1e5dc5f95141c88275d1c"
  SerdSourceRepository* = "https://gitlab.com/drobilla/serd"
  SerdConfigureOptions* = [
    "docs=disabled",
    "html=disabled",
    "singlehtml=disabled",
    "man_html=disabled",
    "tests=disabled",
  ]
  SerdToolsConfigKey* = "package.serdSource.tools"
  SerdNativeBuildDeps* = [
    "meson >=0.56",
    "ninja >=1.10",
    "gcc >=11",
  ]

func serdMesonOptions*(tools: bool): seq[string] =
  ## The Meson options for one choice of the configurables.
  result = @SerdConfigureOptions
  result.add("tools=" & (if tools: "enabled" else: "disabled"))

proc serdRequestedMesonOptions*(): seq[string] =
  ## The Meson options for the configurables as currently set.
  serdMesonOptions(readConfigurable[bool](SerdToolsConfigKey))

package serdSource:
  versions:
    "0.32.10":
      sourceRevision = "v" & SerdVersion
      sourceUrl = SerdSourceUrl
      sourceRepository = SerdSourceRepository

  fetch:
    url: SerdSourceUrl
    sha256: SerdSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.56"
    "ninja >=1.10"
    "gcc >=11"

  buildDeps:
    ## libc and libm only.
    discard

  config:
    ## Build `serdi` and install its man page.
    tools: bool = true

  library libSerd:
    ## `libserd-0.so.0`, `include/serd-0/serd/serd.h` and `serd-0.pc`.
    discard

  executable serdi:
    ## Reads RDF in one syntax and writes it in another.
    discard

  build:
    setCurrentOwningPackageOverride("serdSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = serdRequestedMesonOptions(),
        wrapMode = "nofallback")
      discard pkg.library("libSerd")
      discard pkg.executable("serdi")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
