## Declaration and graph-shape tests for the swaylock source recipe. They
## do not build swaylock.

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
  buildSwaylockSourcePackage()
  findMesonSetupAction().argByName("options").encodedValues()

const ConfigKeys = [
  SwaylockGdkPixbufConfigKey,
  SwaylockBashCompletionsConfigKey,
  SwaylockFishCompletionsConfigKey,
  SwaylockZshCompletionsConfigKey,
]

proc resetAll() =
  for key in ConfigKeys:
    resetConfigurable(key)

suite "swaylockSource source recipe":
  test "pins the signed upstream release tarball":
    let spec = registeredFetchSpec("swaylockSource")
    check spec.packageName == "swaylockSource"
    check spec.url == SwaylockSourceUrl
    check spec.url.startsWith(
      "https://github.com/swaywm/swaylock/releases/download/v" &
      SwaylockVersion & "/")
    check spec.url.endsWith("/swaylock-" & SwaylockVersion & ".tar.gz")
    check spec.hashHex == SwaylockSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("swaylockSource")
    check versions.len == 1
    check versions[0].version == SwaylockVersion
    check versions[0].sourceRevision == "v" & SwaylockVersion
    check versions[0].sourceUrl == SwaylockSourceUrl
    check versions[0].sourceRepository == SwaylockSourceRepository

  test "declares the complete dependency interface":
    check registeredAuthoredNativeBuildDeps("swaylockSource") ==
      @SwaylockNativeBuildDeps
    check registeredBuildDeps("swaylockSource") == @SwaylockBuildDeps
    check registeredRuntimeDeps("swaylockSource") == @SwaylockRuntimeDeps
    check "wayland-scanner" notin registeredBuildDeps("swaylockSource")

  test "authenticates through the catalog's PAM, never the setuid fallback":
    check "pam" in registeredBuildDeps("swaylockSource")
    check "pam" in registeredRuntimeDeps("swaylockSource")
    check "libxcrypt" notin registeredBuildDeps("swaylockSource")
    for gdkPixbuf in [true, false]:
      let options = swaylockMesonOptions(gdkPixbuf = gdkPixbuf)
      check "pam=enabled" in options
      check "pam=disabled" notin options

  test "the configurables are registered with the Nixpkgs defaults":
    resetAll()
    for key in ConfigKeys:
      check key in registeredConfigKeys()
      check readConfigurable[bool](key)

  test "the default build pins every option and takes no fallback":
    resetAll()
    let options = mesonSetupOptions()
    for option in swaylockMesonOptions():
      check option in options
    check "pam=enabled" in options
    check "gdk-pixbuf=enabled" in options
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
      check "gdk-pixbuf=disabled" in options
      check "gdk-pixbuf=enabled" notin options
      check "bash-completions=false" in options
      check "fish-completions=false" in options
      check "zsh-completions=false" in options
      check "pam=enabled" in options
    finally:
      resetAll()

  test "the version string never comes from an enclosing checkout":
    resetAll()
    discard mesonSetupOptions()
    check ("GIT_DIR", "/dev/null") in findMesonSetupAction().env
    var mesonSteps = 0
    for action in registeredBuildActions():
      if action.call.packageName == "meson":
        inc mesonSteps
        check ("GIT_DIR", "/dev/null") in action.env
    check mesonSteps >= 3

  test "publishes the swaylock executable":
    let artifacts = registeredArtifacts("swaylockSource")
    check artifacts.mapIt(it.artifactName) == @["swaylock"]
    check artifacts[0].packageName == "swaylockSource"
    check artifacts[0].kind == dakExecutable
