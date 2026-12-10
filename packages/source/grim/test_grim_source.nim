## Declaration and graph-shape tests for the grim source recipe. They do
## not build grim.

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

proc findMesonSetupAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      return action
  raise newException(ValueError, "meson setup action not found")

proc mesonSetupOptions(): seq[string] =
  ## Lower the build body afresh. A different configuration gives the
  ## setup action a different id, so the target exports go too.
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildGrimSourcePackage()
  findMesonSetupAction().argByName("options").encodedValues()

const ConfigKeys = [
  GrimJpegConfigKey,
  GrimFishCompletionsConfigKey,
]

proc resetAll() =
  for key in ConfigKeys:
    resetConfigurable(key)

suite "grimSource source recipe":
  test "pins the signed upstream release tarball":
    let spec = registeredFetchSpec("grimSource")
    check spec.packageName == "grimSource"
    check spec.url == GrimSourceUrl
    check spec.url.startsWith(
      "https://gitlab.freedesktop.org/emersion/grim/-/releases/v" &
      GrimVersion & "/downloads/")
    check spec.url.endsWith("/grim-" & GrimVersion & ".tar.gz")
    check spec.hashHex == GrimSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("grimSource")
    check versions.len == 1
    check versions[0].version == GrimVersion
    check versions[0].sourceRevision == "v" & GrimVersion
    check versions[0].sourceUrl == GrimSourceUrl
    check versions[0].sourceRepository == GrimSourceRepository

  test "declares the complete dependency interface":
    check registeredAuthoredNativeBuildDeps("grimSource") ==
      @GrimNativeBuildDeps
    check registeredBuildDeps("grimSource") == @GrimBuildDeps
    check registeredRuntimeDeps("grimSource") == @GrimRuntimeDeps
    check "wayland-scanner" notin registeredBuildDeps("grimSource")

  test "the configurables are registered with the Nixpkgs defaults":
    resetAll()
    for key in ConfigKeys:
      check key in registeredConfigKeys()
    check readConfigurable[bool](GrimJpegConfigKey)
    check not readConfigurable[bool](GrimFishCompletionsConfigKey)
    check "package.grimSource.bashCompletions" notin registeredConfigKeys()

  test "the default build pins every option and takes no fallback":
    resetAll()
    let options = mesonSetupOptions()
    for option in grimMesonOptions():
      check option in options
    check "jpeg=enabled" in options
    check "bash-completions=false" in options
    check "fish-completions=false" in options
    check "man-pages=disabled" in options
    check "werror=false" in options
    for option in options:
      check not option.endsWith("=auto")
    let setupAction = findMesonSetupAction()
    check setupAction.argByName("wrapMode").encodedValue == "nofallback"
    check setupAction.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "the configurables reach meson setup":
    resetAll()
    setConfigurable[bool](GrimJpegConfigKey, false)
    setConfigurable[bool](GrimFishCompletionsConfigKey, true)
    try:
      let options = mesonSetupOptions()
      check "jpeg=disabled" in options
      check "jpeg=enabled" notin options
      check "fish-completions=true" in options
      # Needs bash-completion's pkg-config file, which the catalog lacks.
      check "bash-completions=false" in options
      check "man-pages=disabled" in options
    finally:
      resetAll()

  test "publishes the grim executable":
    let artifacts = registeredArtifacts("grimSource")
    check artifacts.mapIt(it.artifactName) == @["grim"]
    check artifacts[0].packageName == "grimSource"
    check artifacts[0].kind == dakExecutable
