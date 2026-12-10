## Interface and graph-shape tests for the wob source recipe.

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

proc mesonSetupOptions(): seq[string] =
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      check action.argByName("wrapMode").encodedValue == "nofallback"
      check action.readOnlyRoots == @["./src"]
      return action.argByName("options").encodedValues()
  raise newException(ValueError, "meson setup action not found")

suite "wobSource source recipe":
  test "pins the signed upstream release asset":
    let spec = registeredFetchSpec("wobSource")
    check spec.url == WobSourceUrl
    check spec.url.startsWith(WobSourceRepository & "/releases/download/" &
      WobVersion & "/")
    check spec.hashHex == WobSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("wobSource")
    check versions.len == 1
    check versions[0].version == WobVersion
    check versions[0].sourceRevision == WobVersion
    check versions[0].sourceUrl == WobSourceUrl
    check versions[0].sourceRepository == WobSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("wobSource") ==
      @WobNativeBuildDeps
    check registeredBuildDeps("wobSource") == @WobBuildDeps
    check registeredRuntimeDeps("wobSource") ==
      @["wayland", "inih", "libseccomp"]

  test "the seccomp configurable is registered and defaults to on":
    check readConfigurable[bool](WobSeccompConfigKey) == true
    check wobSeccompRequested()

  test "builds with the seccomp sandbox and without docs, tests or units":
    resetBuildActionRegistry()
    buildWobSourcePackage()
    let options = mesonSetupOptions()
    for option in wobConfigureOptions(withSeccomp = true):
      check option in options
    check "seccomp=enabled" in options
    check "man-pages=disabled" in options
    check "tests=disabled" in options
    check "systemd-unit-files=disabled" in options
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake", "make"]

  test "overriding the configurable selects the pledge fallback":
    setConfigurable[bool](WobSeccompConfigKey, false)
    try:
      check not wobSeccompRequested()
      # Rebuild with the option off. The meson constructor registers
      # implicit targets, so their registry is reset with the actions.
      resetBuildActionRegistry()
      resetTargetExportRegistry()
      buildWobSourcePackage()
      let options = mesonSetupOptions()
      check "seccomp=disabled" in options
      check "seccomp=enabled" notin options
      for option in wobConfigureOptions(withSeccomp = false):
        check option in options
    finally:
      resetConfigurable(WobSeccompConfigKey)
    check wobSeccompRequested()

  test "publishes the wob executable":
    let artifacts = registeredArtifacts("wobSource")
    check artifacts.mapIt(it.artifactName) == @["wob"]
    check artifacts[0].packageName == "wobSource"
    check artifacts[0].kind == dakExecutable
