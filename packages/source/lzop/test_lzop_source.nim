## Contract tests for the lzop source recipe.
##
## They check the release pin, the declared dependencies and the actions the
## recipe registers. They do not replace a real from-source build.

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

suite "lzopSource source recipe":
  test "pins the upstream 1.04 release archive and its published digest":
    let versions = registeredVersions("lzopSource")
    check versions.len == 1
    check versions[0].version == LzopVersion
    check versions[0].sourceRevision == "1.04"
    check versions[0].sourceUrl == LzopSourceUrl
    check versions[0].sourceRepository == LzopSourceRepository

    let fetch = registeredFetchSpec("lzopSource")
    check fetch.kind == dfkTarball
    check fetch.url == "https://www.lzop.org/download/lzop-1.04.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "7e72b62a8a60aff5200a047eea0773a8fb205caf7acbe1774d95147f305a2f41"
    check fetch.extractStrip == 1

  test "builds and runs against the catalog's lzo":
    check registeredBuildDeps("lzopSource") == @LzopLibraryDeps
    check registeredRuntimeDeps("lzopSource") == @LzopLibraryDeps
    let nativeDeps = registeredAuthoredNativeBuildDeps("lzopSource")
    for tool in ["gcc >=11", "make >=4", "gzip", "patchelf"]:
      check tool in nativeDeps
    # The shipped configure is used as is: nothing regenerates it.
    for tool in ["autoconf", "automake", "libtool", "cmake", "pkg-config"]:
      check not nativeDeps.anyIt(it.startsWith(tool))

  test "configures the shipped script out of tree":
    resetBuildActionRegistry()
    buildLzopSourcePackage()
    let argv = configureAction().argValues("argv")
    check argv[2].endsWith("../src/configure --prefix=/usr " &
      LzopConfigureOptions.join(" ") & " && : > .repro-configure.stamp")
    check "autoreconf" notin argv[2]

  test "pins the build date the binary records":
    resetBuildActionRegistry()
    buildLzopSourcePackage()
    check ("SOURCE_DATE_EPOCH", LzopSourceDateEpoch) in configureAction().env
    for id in ["autotools-make-build-lzopSource-build",
               "autotools-make-install-lzopSource-build"]:
      check ("SOURCE_DATE_EPOCH", "1502323200") in actionById(id).env

  test "publishes the lzop command":
    let artifacts = registeredArtifacts("lzopSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "lzopSource"
    check artifacts[0].artifactName == "lzop"
    check artifacts[0].kind == dakExecutable
