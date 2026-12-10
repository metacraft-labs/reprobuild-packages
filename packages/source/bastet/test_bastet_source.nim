## Interface and graph-shape tests for the Bastet source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc actionById(id: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.id == id:
      return action
  raise newException(ValueError, "action not found: " & id)

proc prepareScript(): string =
  ## The configure-less preparation edge: source patches, then a copy of
  ## the patched tree into the build directory.
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "cp -aL src/. build/" in argv[2]:
      return argv[2]
  raise newException(ValueError, "preparation action not found")

suite "bastetSource source recipe":
  test "pins Debian's unmodified copy of the upstream tag archive":
    let spec = registeredFetchSpec("bastetSource")
    check spec.url == BastetSourceUrl
    check spec.url.endsWith("/bastet_0.43.2.orig.tar.gz")
    check spec.hashHex == BastetSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("bastetSource")
    check versions.len == 1
    check versions[0].version == BastetVersion
    check versions[0].sourceRevision == BastetVersion
    check versions[0].sourceUrl == BastetUpstreamArchiveUrl
    check versions[0].sourceUrl.startsWith(
      BastetSourceRepository & "/archive/refs/tags/")
    check versions[0].sourceRepository == BastetSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("bastetSource") ==
      @BastetNativeBuildDeps
    check registeredBuildDeps("bastetSource") == @BastetBuildDeps
    check registeredRuntimeDeps("bastetSource") == @BastetBuildDeps

  test "applies the upstream fixes before copying the tree":
    resetBuildActionRegistry()
    buildBastetSourcePackage()
    let script = prepareScript()
    check script.startsWith(
      "set -e; " & BastetSourcePatches.join("; ") & "; ")
    check "../src/configure" notin script
    check BastetSourcePatches.len == 4
    # Boost 1.65 removed TR1.
    check "boost::unordered_set<Vertex>" in BastetSourcePatches[0]
    check "#include <boost/unordered_set.hpp>" in BastetSourcePatches[0]
    # Strings go through a "%s" format.
    check BastetSourcePatches[1].endsWith(" ./src/Ui.cpp")
    check "\"%s\"" in BastetSourcePatches[1]
    # The split wide-character ncurses.
    check "-lncursesw -ltinfow" in BastetSourcePatches[2]
    # The appended install target.
    check BastetSourcePatches[3].startsWith(
      "grep -q '^install:' ./src/Makefile || ")
    check "cp -f bastet $(DESTDIR)/usr/bin/" in BastetSourcePatches[3]
    check "cp -f bastet.6 $(DESTDIR)/usr/share/man/man6/" in
      BastetSourcePatches[3]

  test "builds with upstream's flags and installs through the added target":
    resetBuildActionRegistry()
    buildBastetSourcePackage()
    let build = actionById("autotools-make-build-bastetSource-build")
    check build.argValues("targets").len == 0
    # CXXFLAGS and LDFLAGS stay upstream's: a command-line value would
    # replace the Makefile's `+=` additions.
    check build.argValues("vars").len == 0
    let install = actionById("autotools-make-install-bastetSource-build")
    check install.argValues("targets") == @["install"]
    let installVars = install.argValues("vars")
    check installVars.len == 1
    check installVars[0].startsWith("DESTDIR=")

  test "publishes the game":
    let artifacts = registeredArtifacts("bastetSource")
    check artifacts.mapIt(it.artifactName) == @["bastet"]
    check artifacts[0].packageName == "bastetSource"
    check artifacts[0].kind == dakExecutable
