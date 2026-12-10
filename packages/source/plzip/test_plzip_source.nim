## Contract tests for the plzip source recipe.
##
## They check the release pin, the dependency on the catalog's lzlib and
## the command the recipe publishes. They do not replace a real from-source
## build.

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
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

suite "plzipSource source recipe":
  test "pins the upstream 1.13 release archive and its announced digest":
    let versions = registeredVersions("plzipSource")
    check versions.len == 1
    check versions[0].version == PlzipVersion
    check versions[0].sourceRevision == "1.13"
    check versions[0].sourceUrl == PlzipSourceUrl
    check versions[0].sourceRepository == PlzipSourceRepository

    let fetch = registeredFetchSpec("plzipSource")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://download.savannah.gnu.org/releases/lzip/plzip/plzip-1.13.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "64d49dde20daa5fdff2b3ff28e3348082de10dd54eb10df6da7d1bc6c7a6db64"
    check fetch.extractStrip == 1

  test "builds and runs against the catalog's lzlib":
    check registeredBuildDeps("plzipSource") == @PlzipLibraryDeps
    check registeredRuntimeDeps("plzipSource") == @PlzipLibraryDeps
    let nativeDeps = registeredAuthoredNativeBuildDeps("plzipSource")
    for tool in ["gcc >=11", "make >=4", "gzip"]:
      check tool in nativeDeps
    for tool in ["lzip", "texinfo", "autoconf", "automake"]:
      check not nativeDeps.anyIt(it.startsWith(tool))

  test "every build action sees lzlib":
    resetBuildActionRegistry()
    buildPlzipSourcePackage()
    check "lzlib" in configureAction().toolIdentityRefs
    for id in ["autotools-make-build-plzipSource-build",
               "autotools-make-install-plzipSource-build"]:
      check "lzlib" in actionById(id).toolIdentityRefs

  test "configures the shipped script out of tree with its defaults":
    resetBuildActionRegistry()
    buildPlzipSourcePackage()
    let argv = configureAction().argValues("argv")
    check argv[2].endsWith(
      "../src/configure --prefix=/usr && : > .repro-configure.stamp")
    let cleanup = actionById("autotools-la-cleanup-plzipSource-build")
    check ("( " & PlzipInfoDirCleanup & " ); ") in cleanup.argValues("argv")[2]

  test "publishes the plzip command":
    let artifacts = registeredArtifacts("plzipSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "plzipSource"
    check artifacts[0].artifactName == "plzip"
    check artifacts[0].kind == dakExecutable
