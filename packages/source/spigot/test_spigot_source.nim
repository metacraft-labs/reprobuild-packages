## Contract tests for the spigot source recipe.
##
## They check the release pin, the libraries it builds against, the CMake
## cache variables, the source patches and the command the recipe publishes.
## They do not replace a real from-source build.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc actionById(id: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.id == id:
      return action
  raise newException(ValueError, "action not found: " & id)

proc carries(action: BuildActionDef; value: string): bool =
  ## Whether one of the action's arguments is the cache variable `value`,
  ## spelled as given or as a `-D` definition.
  for arg in action.call.arguments:
    let parts = arg.encodedValue.split('\x1f')
    if value in parts or ("-D" & value) in parts:
      return true
  false

suite "spigotSource source recipe":
  test "pins the 20261009.b2c2295 release archive and its digest":
    let versions = registeredVersions("spigotSource")
    check versions.len == 1
    check versions[0].version == SpigotVersion
    check versions[0].sourceRevision == "b2c2295"
    check versions[0].sourceUrl == SpigotSourceUrl
    check versions[0].sourceRepository == SpigotSourceRepository

    let fetch = registeredFetchSpec("spigotSource")
    check fetch.kind == dfkTarball
    check fetch.url == "https://www.chiark.greenend.org.uk/~sgtatham/" &
      "spigot/spigot-20261009.b2c2295.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "2433c4e1f64248f6ed65aacc79f5607360412e9aca01cd52eabec8a06ec331ae"
    check fetch.extractStrip == 1

  test "builds and runs against the catalog's gmp and ncurses":
    check registeredBuildDeps("spigotSource") == @SpigotLibraryDeps
    check registeredRuntimeDeps("spigotSource") == @SpigotLibraryDeps
    let nativeDeps = registeredAuthoredNativeBuildDeps("spigotSource")
    for tool in ["cmake >=3.16", "ninja >=1.10", "gcc >=11", "gzip"]:
      check tool in nativeDeps
    for tool in ["autoconf", "automake", "halibut"]:
      check not nativeDeps.anyIt(it.startsWith(tool))

  test "configures a release build that uses GMP and wide-character curses":
    resetBuildActionRegistry()
    buildSpigotSourcePackage()
    let configure = registeredBuildActions().filterIt(
      it.carries("USE_GMP=ON"))
    check configure.len == 1
    for value in SpigotCacheVars:
      check configure[0].carries(value)
    for value in ["CURSES_NEED_WIDE=ON", "CURSES_HAVE_NCURSES_H=ON",
                  "CURSES_EXTRA_LIBRARY:STRING=tinfow"]:
      check configure[0].carries(value)
    let build = actionById("cmake-build-spigotSource")
    for dep in ["gmp", "ncurses"]:
      check dep in build.toolIdentityRefs

  test "the source patch makes a missing GMP a configure error":
    check SpigotRequireGmpPatch.startsWith("sed -i ")
    check "message(\"-- Bigint provider: internal\")" in
      SpigotRequireGmpPatch
    check "FATAL_ERROR" in SpigotRequireGmpPatch
    check SpigotRequireGmpPatch.endsWith(" src/CMakeLists.txt")

  test "the source patch makes a missing curses a configure error":
    check SpigotRequireCursesPatch.startsWith(
      "sed -i 's/^include(FindCurses)$/find_package(Curses REQUIRED)/' " &
      "src/CMakeLists.txt && ")
    check SpigotRequireCursesPatch.endsWith(
      "grep -q '^find_package(Curses REQUIRED)$' src/CMakeLists.txt")

  test "publishes the spigot command":
    let artifacts = registeredArtifacts("spigotSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "spigotSource"
    check artifacts[0].artifactName == "spigot"
    check artifacts[0].kind == dakExecutable
