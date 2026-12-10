## Interface and graph-shape tests for the LXC source recipe.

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

proc rebuild() =
  ## Re-run the build body. The target-export registry is reset too: the
  ## Meson actions export implicit targets, and a second registration of
  ## the same name is refused.
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildLxcSourcePackage()

proc setupOptions(): seq[string] =
  ## The recipe's own options, after the constructor's leading `libdir=lib`.
  rebuild()
  let options = findMesonSetupAction().argByName("options").encodedValues()
  check options[0] == "libdir=lib"
  options[1 .. ^1]

const ConfigKeys = [
  LxcSeccompConfigKey,
  LxcCapabilitiesConfigKey,
  LxcOpensslConfigKey,
  LxcDbusConfigKey,
]

suite "lxcSource source recipe":
  test "pins the 6.0 LTS release tarball":
    let spec = registeredFetchSpec("lxcSource")
    check LxcVersion.startsWith("6.0.")
    check spec.url == LxcSourceUrl
    check spec.url.startsWith("https://linuxcontainers.org/downloads/lxc/")
    check spec.url.endsWith("/lxc-" & LxcVersion & ".tar.gz")
    check spec.hashHex == LxcSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("lxcSource")
    check versions.len == 1
    check versions[0].version == LxcVersion
    check versions[0].sourceRevision == "v" & LxcVersion
    check versions[0].sourceUrl == LxcSourceUrl
    check versions[0].sourceRepository == LxcSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("lxcSource") ==
      @LxcNativeBuildDeps
    check registeredBuildDeps("lxcSource") == @LxcBuildDeps
    check registeredRuntimeDeps("lxcSource") == @LxcRuntimeDeps

  test "the four feature configurables are declared and on by default":
    for key in ConfigKeys:
      check key in registeredConfigKeys()
      check readConfigurable[bool](key) == true
    check lxcRequestedMesonOptions() == lxcMesonOptions()

  test "configures Meson with every feature decided by the recipe":
    let options = setupOptions()
    check options == lxcMesonOptions()
    for option in LxcBaseMesonOptions:
      check option in options
    for option in ["seccomp=true", "capabilities=true", "openssl=true",
                   "dbus=true"]:
      check option in options
    # Optional upstream features whose libraries the catalog lacks are
    # switched off explicitly rather than left to a host probe.
    for option in ["apparmor=false", "selinux=false", "man=false"]:
      check option in options
    # Paths upstream would otherwise derive from the build host.
    check "distrosysconfdir=default" in options
    check "systemd-unitdir=/usr/lib/systemd/system" in options
    let setup = findMesonSetupAction()
    check setup.argByName("wrapMode").encodedValue == "nofallback"
    check setup.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "installs the commands as one multi-call binary":
    let options = setupOptions()
    check "tools-multicall=true" in options
    check "tools=false" in options

  test "pins the build date Meson would otherwise take from the clock":
    rebuild()
    var mesonEdges = 0
    for action in registeredBuildActions():
      if action.call.packageName != "meson":
        continue
      inc mesonEdges
      check ("SOURCE_DATE_EPOCH", "315532800") in action.env
    check mesonEdges > 0

  test "each configurable turns its Meson feature off":
    check "seccomp=false" in lxcMesonOptions(seccomp = false)
    check "capabilities=false" in lxcMesonOptions(capabilities = false)
    check "openssl=false" in lxcMesonOptions(openssl = false)
    check "dbus=false" in lxcMesonOptions(dbus = false)
    for key in ConfigKeys:
      setConfigurable[bool](key, false)
    try:
      let options = setupOptions()
      for feature in ["seccomp", "capabilities", "openssl", "dbus"]:
        check (feature & "=false") in options
        check (feature & "=true") notin options
      check options == lxcMesonOptions(false, false, false, false)
    finally:
      for key in ConfigKeys:
        resetConfigurable(key)
    check lxcRequestedMesonOptions() == lxcMesonOptions()

  test "publishes the commands and the library":
    let artifacts = registeredArtifacts("lxcSource")
    check artifacts.mapIt(it.artifactName) == @["lxc", "libLxc"]
    for art in artifacts:
      check art.packageName == "lxcSource"
    check artifacts[0].kind == dakExecutable
    check artifacts[1].kind == dakLibrary
