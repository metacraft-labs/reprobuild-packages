## Contract tests for the libtracefs source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "libtracefsSource source recipe":
  test "pins the cgit snapshot of the release tag":
    let spec = registeredFetchSpec("libtracefsSource")
    check spec.url == LibtracefsSourceUrl
    check spec.url.startsWith(LibtracefsSourceRepository & "/snapshot/")
    check spec.url.endsWith("/libtracefs-1.8.4.tar.gz")
    check spec.hashHex == LibtracefsSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("libtracefsSource")
    check versions.len == 1
    check versions[0].version == LibtracefsVersion
    check versions[0].sourceRevision == "libtracefs-1.8.4"
    check versions[0].sourceUrl == LibtracefsSourceUrl
    check versions[0].sourceRepository == LibtracefsSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("libtracefsSource") ==
      @LibtracefsNativeBuildDeps
    check registeredBuildDeps("libtracefsSource") == @LibtracefsBuildDeps
    check registeredRuntimeDeps("libtracefsSource") == @LibtracefsBuildDeps
    # The release tarball ships the generated sqlhist parser.
    for tool in ["flex", "bison", "meson"]:
      check registeredAuthoredNativeBuildDeps("libtracefsSource").allIt(
        not it.startsWith(tool))

  test "configurables default to upstream's behaviour":
    check LibtracefsBashCompletionConfigKey in registeredConfigKeys()
    check LibtracefsVsockConfigKey in registeredConfigKeys()
    check libtracefsBashCompletionRequested()
    check libtracefsVsockRequested()
    check libtracefsInstallTarget() == "install"
    check libtracefsInstallTarget(bashCompletion = false) == "install_libs"
    check libtracefsMakeVars() == @LibtracefsMakeVars
    check libtracefsMakeVars(vsock = false) ==
      @LibtracefsMakeVars & @["NO_VSOCK=1"]

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildLibtracefsSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in LibtracefsMakeVars:
        check value in vars
      check "NO_VSOCK=1" notin vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake", "ninja"]

  test "publishes the shared library":
    let artifacts = registeredArtifacts("libtracefsSource")
    check artifacts.mapIt(it.artifactName) == @["libTracefs"]
    check artifacts[0].packageName == "libtracefsSource"
    check artifacts[0].kind == dakLibrary
