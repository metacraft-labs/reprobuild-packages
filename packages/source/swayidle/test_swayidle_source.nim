## Declaration and graph-shape tests for the swayidle source recipe. They
## do not build swayidle.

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
  buildSwayidleSourcePackage()
  findMesonSetupAction().argByName("options").encodedValues()

const ConfigKeys = [
  SwayidleLogindConfigKey,
  SwayidleBashCompletionsConfigKey,
  SwayidleFishCompletionsConfigKey,
  SwayidleZshCompletionsConfigKey,
]

proc resetAll() =
  for key in ConfigKeys:
    resetConfigurable(key)

suite "swayidleSource source recipe":
  test "pins the signed upstream release tarball":
    let spec = registeredFetchSpec("swayidleSource")
    check spec.packageName == "swayidleSource"
    check spec.url == SwayidleSourceUrl
    check spec.url.startsWith(
      "https://github.com/swaywm/swayidle/releases/download/v" &
      SwayidleVersion & "/")
    check spec.url.endsWith("/swayidle-" & SwayidleVersion & ".tar.gz")
    check spec.hashHex == SwayidleSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("swayidleSource")
    check versions.len == 1
    check versions[0].version == SwayidleVersion
    check versions[0].sourceRevision == "v" & SwayidleVersion
    check versions[0].sourceUrl == SwayidleSourceUrl
    check versions[0].sourceRepository == SwayidleSourceRepository

  test "declares the complete dependency interface":
    check registeredAuthoredNativeBuildDeps("swayidleSource") ==
      @SwayidleNativeBuildDeps
    check registeredBuildDeps("swayidleSource") == @SwayidleBuildDeps
    check registeredRuntimeDeps("swayidleSource") == @SwayidleRuntimeDeps
    check "wayland-scanner" notin registeredBuildDeps("swayidleSource")

  test "the configurables are registered with the Nixpkgs defaults":
    resetAll()
    for key in ConfigKeys:
      check key in registeredConfigKeys()
      check readConfigurable[bool](key)

  test "the default build pins every option and takes no fallback":
    resetAll()
    let options = mesonSetupOptions()
    for option in swayidleMesonOptions():
      check option in options
    check "logind=enabled" in options
    check "logind-provider=systemd" in options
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
      check "logind=disabled" in options
      check "logind=enabled" notin options
      check "bash-completions=false" in options
      check "fish-completions=false" in options
      check "zsh-completions=false" in options
      check "man-pages=disabled" in options
    finally:
      resetAll()

  test "publishes the swayidle executable":
    let artifacts = registeredArtifacts("swayidleSource")
    check artifacts.mapIt(it.artifactName) == @["swayidle"]
    check artifacts[0].packageName == "swayidleSource"
    check artifacts[0].kind == dakExecutable
