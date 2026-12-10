## Contract tests for the lzlib source recipe.
##
## They check the release pin, the configure flags and the library the
## recipe publishes. They do not replace a real from-source build.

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

suite "lzlibSource source recipe":
  test "pins the upstream 1.16 release archive and its announced digest":
    let versions = registeredVersions("lzlibSource")
    check versions.len == 1
    check versions[0].version == LzlibVersion
    check versions[0].sourceRevision == "1.16"
    check versions[0].sourceUrl == LzlibSourceUrl
    check versions[0].sourceRepository == LzlibSourceRepository

    let fetch = registeredFetchSpec("lzlibSource")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://download.savannah.gnu.org/releases/lzip/lzlib/lzlib-1.16.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "203228de911780309dad6813e51541d7ea89469784f01cb661edba080ff1b038"
    check fetch.extractStrip == 1

  test "needs no lzip, texinfo or autotools to build":
    let nativeDeps = registeredAuthoredNativeBuildDeps("lzlibSource")
    for tool in ["gcc >=11", "make >=4", "gzip", "ln"]:
      check tool in nativeDeps
    for tool in ["lzip", "texinfo", "autoconf", "automake", "libtool"]:
      check not nativeDeps.anyIt(it.startsWith(tool))
    check registeredBuildDeps("lzlibSource").len == 0
    check registeredRuntimeDeps("lzlibSource").len == 0

  test "builds the shared library and never runs ldconfig":
    resetBuildActionRegistry()
    buildLzlibSourcePackage()
    let argv = configureAction().argValues("argv")
    check argv[2].endsWith(
      "../src/configure --prefix=/usr --enable-shared --disable-ldconfig" &
      " && : > .repro-configure.stamp")
    check "autoreconf" notin argv[2]
    let install = actionById("autotools-make-install-lzlibSource-build")
    check install.argValues("targets") == @["install"]

  test "drops the info directory index the build machine may write":
    resetBuildActionRegistry()
    buildLzlibSourcePackage()
    let cleanup = actionById("autotools-la-cleanup-lzlibSource-build")
    check ("( " & LzlibInfoDirCleanup & " ); ") in cleanup.argValues("argv")[2]

  test "publishes liblz":
    let artifacts = registeredArtifacts("lzlibSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "lzlibSource"
    check artifacts[0].artifactName == "libLz"
    check artifacts[0].kind == dakLibrary
