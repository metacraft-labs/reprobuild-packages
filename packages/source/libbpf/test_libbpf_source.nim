## Contract tests for the libbpf source recipe.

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

proc argvValues(): seq[string] =
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.name == "argv":
        result.add(arg.encodedValue)

suite "libbpfSource source recipe":
  test "pins the GitHub tag archive":
    let spec = registeredFetchSpec("libbpfSource")
    check spec.url == LibbpfSourceUrl
    check spec.url ==
      "https://github.com/libbpf/libbpf/archive/refs/tags/v1.8.0.tar.gz"
    check spec.hashHex == LibbpfSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("libbpfSource")
    check versions.len == 1
    check versions[0].version == LibbpfVersion
    check versions[0].sourceRevision == "v1.8.0"
    check versions[0].sourceUrl == LibbpfSourceUrl
    check versions[0].sourceRepository == LibbpfSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("libbpfSource") ==
      @LibbpfNativeBuildDeps
    check registeredBuildDeps("libbpfSource") == @LibbpfBuildDeps
    check registeredRuntimeDeps("libbpfSource") == @LibbpfBuildDeps

  test "the uapiHeaders configurable defaults off":
    check LibbpfUapiHeadersConfigKey in registeredConfigKeys()
    check not libbpfUapiHeadersRequested()
    let plain = libbpfForwardingMakefile()
    check plain.contains("$(MAKE) -C src install\\n")
    check "install_uapi_headers" notin plain
    check libbpfForwardingMakefile(uapiHeaders = true).contains(
      "$(MAKE) -C src install install_uapi_headers\\n")

  test "forwards the build to src/ with an explicit LIBDIR":
    resetBuildActionRegistry()
    buildLibbpfSourcePackage()
    check argvValues().anyIt(it.contains(libbpfForwardingMakefile()))
    # The configure step declares the build tree's root `Makefile`.
    check libbpfForwardingMakefile().endsWith("> ./src/Makefile")
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in LibbpfMakeVars:
        check value in vars
      check vars.allIt(not it.startsWith("BUILD_STATIC_ONLY"))
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes the library":
    let artifacts = registeredArtifacts("libbpfSource")
    check artifacts.mapIt(it.artifactName) == @["libBpf"]
    check artifacts[0].packageName == "libbpfSource"
    check artifacts[0].kind == dakLibrary
