## Declaration and graph-shape tests for the mako source recipe. They do
## not build mako.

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
  buildMakoSourcePackage()
  findMesonSetupAction().argByName("options").encodedValues()

const ConfigKeys = [
  MakoIconsConfigKey,
  MakoBashCompletionsConfigKey,
  MakoFishCompletionsConfigKey,
  MakoZshCompletionsConfigKey,
]

proc resetAll() =
  for key in ConfigKeys:
    resetConfigurable(key)

suite "makoSource source recipe":
  test "pins the signed upstream release tarball":
    let spec = registeredFetchSpec("makoSource")
    check spec.packageName == "makoSource"
    check spec.url == MakoSourceUrl
    check spec.url.startsWith(
      "https://github.com/emersion/mako/releases/download/v" & MakoVersion &
      "/")
    check spec.url.endsWith("/mako-" & MakoVersion & ".tar.gz")
    check spec.hashHex == MakoSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("makoSource")
    check versions.len == 1
    check versions[0].version == MakoVersion
    check versions[0].sourceRevision == "v" & MakoVersion
    check versions[0].sourceUrl == MakoSourceUrl
    check versions[0].sourceRepository == MakoSourceRepository

  test "declares the complete dependency interface":
    check registeredAuthoredNativeBuildDeps("makoSource") ==
      @MakoNativeBuildDeps
    check registeredBuildDeps("makoSource") == @MakoBuildDeps
    check registeredRuntimeDeps("makoSource") == @MakoRuntimeDeps
    check "wayland-scanner" notin registeredBuildDeps("makoSource")

  test "sd-bus comes from the catalog's systemd in every configuration":
    check "systemd" in registeredBuildDeps("makoSource")
    check "systemd" in registeredRuntimeDeps("makoSource")
    for icons in [true, false]:
      check "sd-bus-provider=libsystemd" in makoMesonOptions(icons = icons)

  test "the configurables are registered with the Nixpkgs defaults":
    resetAll()
    for key in ConfigKeys:
      check key in registeredConfigKeys()
      check readConfigurable[bool](key)

  test "the default build pins every option and takes no fallback":
    resetAll()
    let options = mesonSetupOptions()
    for option in makoMesonOptions():
      check option in options
    check "sd-bus-provider=libsystemd" in options
    check "icons=enabled" in options
    check "bash-completions=true" in options
    check "fish-completions=true" in options
    check "zsh-completions=true" in options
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
    for key in ConfigKeys:
      setConfigurable[bool](key, false)
    try:
      let options = mesonSetupOptions()
      check "icons=disabled" in options
      check "icons=enabled" notin options
      check "bash-completions=false" in options
      check "fish-completions=false" in options
      check "zsh-completions=false" in options
      check "sd-bus-provider=libsystemd" in options
    finally:
      resetAll()

  test "publishes the daemon and its control client":
    let artifacts = registeredArtifacts("makoSource")
    check artifacts.mapIt(it.artifactName) == @["mako", "makoctl"]
    for artifact in artifacts:
      check artifact.packageName == "makoSource"
      check artifact.kind == dakExecutable
