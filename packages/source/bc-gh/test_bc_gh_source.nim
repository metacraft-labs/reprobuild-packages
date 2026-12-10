## Contract tests for the bc-gh source recipe.
##
## They check the release pin, the `configure.sh` options, the `-gh` suffix
## that keeps it apart from GNU bc, and the commands the recipe publishes.
## They do not replace a real from-source build.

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

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure.sh " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

suite "bcGhSource source recipe":
  test "pins the upstream 7.1.0 release archive and its digest":
    let versions = registeredVersions("bcGhSource")
    check versions.len == 1
    check versions[0].version == BcGhVersion
    check versions[0].sourceRevision == "7.1.0"
    check versions[0].sourceUrl == BcGhSourceUrl
    check versions[0].sourceRepository == BcGhSourceRepository

    let fetch = registeredFetchSpec("bcGhSource")
    check fetch.kind == dfkTarball
    check fetch.url == "https://github.com/gavinhoward/bc/releases/" &
      "download/7.1.0/bc-7.1.0.tar.xz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "1f13663ba0f2435b684321714a4d0b9fff32bb951fc78dc7424cd69bba5c0d3a"
    check fetch.extractStrip == 1

  test "needs only a C compiler and make":
    check registeredBuildDeps("bcGhSource").len == 0
    check registeredRuntimeDeps("bcGhSource").len == 0
    let nativeDeps = registeredAuthoredNativeBuildDeps("bcGhSource")
    for tool in ["gcc >=11", "make >=4", "xz"]:
      check tool in nativeDeps
    for tool in ["readline", "editline", "pandoc", "gencat", "bc"]:
      check not nativeDeps.anyIt(it == tool or it.startsWith(tool & " "))

  test "configures in the source tree, optimized, without message catalogs":
    resetBuildActionRegistry()
    buildBcGhSourcePackage()
    let script = configureAction().argValues("argv")[2]
    check "cd src && " in script
    check script.endsWith("../src/configure.sh --prefix=/usr --opt=3 " &
      "--disable-nls")
    check not script.contains("rm -rf")

  test "every action builds the -gh names with gcc":
    resetBuildActionRegistry()
    buildBcGhSourcePackage()
    for action in [configureAction(),
                   actionById("autotools-make-build-bcGhSource-src"),
                   actionById("autotools-make-install-bcGhSource-src")]:
      check ("EXECSUFFIX", "-gh") in action.env
      check ("CC", "gcc") in action.env

  test "publishes bc-gh and dc-gh":
    let artifacts = registeredArtifacts("bcGhSource")
    check artifacts.len == 2
    check artifacts.mapIt(it.artifactName) == @["bc-gh", "dc-gh"]
    check artifacts.allIt(it.kind == dakExecutable and
      it.packageName == "bcGhSource")
