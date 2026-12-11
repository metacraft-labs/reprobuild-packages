## Interface, configurable and graph-shape tests for the UPower source recipe.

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

proc evaluate() =
  ## A fresh evaluation of the build body, as `buildPackageFragment` runs
  ## it: the setup action's identity depends on its options, so a build
  ## with other options needs the target exports cleared too.
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildUpowerSourcePackage()

proc setupOptions(): seq[string] =
  evaluate()
  findMesonSetupAction().argByName("options").encodedValues()

suite "upowerSource source recipe":
  test "pins the GitLab tag archive":
    let spec = registeredFetchSpec("upowerSource")
    check spec.url == UpowerSourceUrl
    check spec.url.startsWith(UpowerSourceRepository & "/-/archive/v")
    check spec.url.endsWith("/upower-v" & UpowerVersion & ".tar.gz")
    check spec.hashHex == UpowerSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("upowerSource")
    check versions.len == 1
    check versions[0].version == UpowerVersion
    check versions[0].sourceRevision == "v" & UpowerVersion
    check versions[0].sourceUrl == UpowerSourceUrl
    check versions[0].sourceRepository == UpowerSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("upowerSource") ==
      @UpowerNativeBuildDeps
    check registeredBuildDeps("upowerSource") == @UpowerBuildDeps
    check registeredRuntimeDeps("upowerSource") == @UpowerRuntimeDeps

  test "installs units, D-Bus files and udev data under its own /usr":
    let options = setupOptions()
    for option in UpowerConfigureOptions:
      check option in options
    check "systemdsystemunitdir=/usr/lib/systemd/system" in options
    check "udevrulesdir=/usr/lib/udev/rules.d" in options
    check "udevhwdbdir=/usr/lib/udev/hwdb.d" in options
    check "os_backend=linux" in options
    check findMesonSetupAction().readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "builds without documentation tools or libimobiledevice":
    let options = setupOptions()
    check "man=false" in options
    check "gtk-doc=false" in options
    check "idevice=disabled" in options
    check "installed_tests=false" in options

  test "finds GLib's GIR files and polkit's ITS rules":
    evaluate()
    var mesonEdges = 0
    for action in registeredBuildActions():
      if action.call.packageName != "meson":
        continue
      inc mesonEdges
      for entry in upowerBuildEnv():
        check entry in action.env
    check mesonEdges > 0
    let names = upowerBuildEnv().mapIt(it[0])
    check names == @["GI_GIR_PATH", "XDG_DATA_DIRS", "GETTEXTDATADIRS"]
    check upowerBuildEnv()[0][1].endsWith(
      "/glib2-introspection/.repro/output/install/usr/share/gir-1.0")
    check upowerBuildEnv()[2][1].endsWith(
      "/polkit/.repro/output/install/usr/share/gettext")

  test "the introspection configurable is registered and on by default":
    check UpowerIntrospectionConfigKey in registeredConfigKeys()
    check readConfigurable[bool](UpowerIntrospectionConfigKey)
    check upowerIntrospectionRequested()
    let options = setupOptions()
    check "introspection=enabled" in options
    check "introspection=disabled" notin options

  test "overriding the configurable drops the introspection data":
    setConfigurable[bool](UpowerIntrospectionConfigKey, false)
    try:
      check not upowerIntrospectionRequested()
      let options = setupOptions()
      check "introspection=disabled" in options
      check "introspection=enabled" notin options
    finally:
      resetConfigurable(UpowerIntrospectionConfigKey)
    check upowerIntrospectionRequested()

  test "publishes the daemon, the client and the library":
    let artifacts = registeredArtifacts("upowerSource")
    check artifacts.mapIt(it.artifactName) ==
      @["upowerd", "upower", "libUpowerGlib"]
    check artifacts.mapIt(it.kind) ==
      @[dakExecutable, dakExecutable, dakLibrary]
    for artifact in artifacts:
      check artifact.packageName == "upowerSource"
