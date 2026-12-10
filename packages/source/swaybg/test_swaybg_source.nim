## Declaration and graph-shape tests for the swaybg source recipe. They do
## not build swaybg.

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
  buildSwaybgSourcePackage()
  findMesonSetupAction().argByName("options").encodedValues()

suite "swaybgSource source recipe":
  test "pins the signed upstream release tarball":
    let spec = registeredFetchSpec("swaybgSource")
    check spec.packageName == "swaybgSource"
    check spec.url == SwaybgSourceUrl
    check spec.url.startsWith(
      "https://github.com/swaywm/swaybg/releases/download/v" & SwaybgVersion &
      "/")
    check spec.url.endsWith("/swaybg-" & SwaybgVersion & ".tar.gz")
    check spec.hashHex == SwaybgSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("swaybgSource")
    check versions.len == 1
    check versions[0].version == SwaybgVersion
    check versions[0].sourceRevision == "v" & SwaybgVersion
    check versions[0].sourceUrl == SwaybgSourceUrl
    check versions[0].sourceRepository == SwaybgSourceRepository

  test "declares the complete dependency interface":
    check registeredAuthoredNativeBuildDeps("swaybgSource") ==
      @SwaybgNativeBuildDeps
    check registeredBuildDeps("swaybgSource") == @SwaybgBuildDeps
    check registeredRuntimeDeps("swaybgSource") == @SwaybgRuntimeDeps
    check "wayland-scanner" notin registeredBuildDeps("swaybgSource")

  test "the gdkPixbuf configurable is registered, on by default":
    resetConfigurable(SwaybgGdkPixbufConfigKey)
    check SwaybgGdkPixbufConfigKey in registeredConfigKeys()
    check readConfigurable[bool](SwaybgGdkPixbufConfigKey)

  test "the default build pins every option and takes no fallback":
    resetConfigurable(SwaybgGdkPixbufConfigKey)
    let options = mesonSetupOptions()
    for option in swaybgMesonOptions():
      check option in options
    check "gdk-pixbuf=enabled" in options
    check "man-pages=disabled" in options
    check "werror=false" in options
    for option in options:
      check not option.endsWith("=auto")
    let setupAction = findMesonSetupAction()
    check setupAction.argByName("wrapMode").encodedValue == "nofallback"
    check setupAction.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "turning gdkPixbuf off reaches meson setup":
    setConfigurable[bool](SwaybgGdkPixbufConfigKey, false)
    try:
      let options = mesonSetupOptions()
      check "gdk-pixbuf=disabled" in options
      check "gdk-pixbuf=enabled" notin options
      check "man-pages=disabled" in options
    finally:
      resetConfigurable(SwaybgGdkPixbufConfigKey)

  test "publishes the swaybg executable":
    let artifacts = registeredArtifacts("swaybgSource")
    check artifacts.mapIt(it.artifactName) == @["swaybg"]
    check artifacts[0].packageName == "swaybgSource"
    check artifacts[0].kind == dakExecutable
