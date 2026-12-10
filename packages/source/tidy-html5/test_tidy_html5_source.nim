## The `tidy-html5` from-source recipe.
##
## What these cases guard: the pinned tag archive and its digest, the
## command and library the recipe stages (and that the command is the one
## the interface declares), and the cache variables that make the build
## work with CMake 4 and not depend on whether the host has `xsltproc`.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/tidy-html5/repro" as tidyHtml5Interface

proc commandLines(): seq[string] =
  ## Every argument value the registered build actions carry.
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.encodedValue.len > 0:
        for value in arg.encodedValue.split('\x1f'):
          result.add(value)

proc carried(needle: string): bool =
  commandLines().anyIt(it.contains(needle))

suite "tidyHtml5Source pins the 5.8.0 tag":
  test "fetches the upstream tag archive by digest":
    let versions = registeredVersions("tidyHtml5Source")
    check versions.len == 1
    check versions[0].version == "5.8.0"
    check versions[0].sourceRevision == "5.8.0"
    check versions[0].sourceRepository == "https://github.com/htacg/tidy-html5"

    let fetch = registeredFetchSpec("tidyHtml5Source")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://github.com/htacg/tidy-html5/archive/refs/tags/5.8.0.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "59c86d5b2e452f63c5cdb29c866a12a4c55b1741d7025cf2f3ce0cde99b0660e"
    # `tidy-html5-5.8.0/` wraps the tree; without the strip the
    # `CMakeLists.txt` would land a level too deep.
    check fetch.extractStrip == 1

suite "tidyHtml5Source artifacts":
  test "stages the tidy command and the libtidy library":
    let artifacts = registeredArtifacts("tidyHtml5Source")
    check artifacts.len == 2
    check artifacts.anyIt(it.artifactName == "tidy" and
                          it.kind == dakExecutable)
    check artifacts.anyIt(it.artifactName == "libtidy" and
                          it.kind == dakLibrary)

  test "the command is the one the interface declares":
    let declared = registeredArtifacts("tidy-html5")
    check declared.len == 1
    check declared[0].artifactName == "tidy"
    check declared[0].kind == dakExecutable

suite "tidyHtml5Source configuration":
  test "configures with CMake 4's policy floor":
    check "CMAKE_POLICY_VERSION_MINIMUM=3.5" in TidyHtml5CacheVars
    check carried("CMAKE_POLICY_VERSION_MINIMUM=3.5")

  test "never builds the man page, whatever the host has":
    # The man page needs `xsltproc` and runs the built binary; a build
    # that found a host `xsltproc` would install a file the recipe does
    # not declare. The preset keeps `find_program` from searching.
    check "XSLTPROC_FOUND=OFF" in TidyHtml5CacheVars
    check carried("XSLTPROC_FOUND=OFF")
    check not carried("HOST_TIDY")

  test "keeps upstream's library and console defaults":
    for variable in ["BUILD_SHARED_LIB=ON", "TIDY_CONSOLE_SHARED=OFF",
                     "SUPPORT_CONSOLE_APP=ON", "SUPPORT_LOCALIZATIONS=ON",
                     "CMAKE_BUILD_TYPE=Release"]:
      check variable in TidyHtml5CacheVars
      check carried(variable)

  test "declares the CMake toolchain and no man page tools":
    let nativeDeps = registeredNativeBuildDeps("tidyHtml5Source")
    for tool in ["cmake", "ninja", "gcc", "sha256sum", "tar"]:
      check nativeDeps.anyIt(it.startsWith(tool))
    for absent in ["xsltproc", "libxslt", "meson", "cargo", "go "]:
      check not nativeDeps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("tidyHtml5Source").len == 0
