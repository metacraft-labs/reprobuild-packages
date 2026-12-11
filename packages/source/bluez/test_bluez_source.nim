## Interface, configurable and graph-shape tests for the BlueZ source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argvOf(action: BuildActionDef): string =
  for argument in action.call.arguments:
    if argument.name == "argv":
      return argument.encodedValue
  ""

proc configureScript(): string =
  ## The `sh -c` body of the out-of-tree configure action.
  for action in registeredBuildActions():
    let argv = action.argvOf()
    if "/configure " in argv:
      return argv.split('\x1f')[^1]
  raise newException(ValueError, "configure action not found")

proc postInstallScript(): string =
  for action in registeredBuildActions():
    if action.id.startsWith("autotools-la-cleanup-bluezSource-"):
      return action.argvOf().split('\x1f')[^1]
  raise newException(ValueError, "post-install action not found")

suite "bluezSource source recipe":
  test "pins the kernel.org release tarball":
    let spec = registeredFetchSpec("bluezSource")
    check spec.url == BluezSourceUrl
    check spec.url.startsWith("https://www.kernel.org/pub/linux/bluetooth/")
    check spec.url.endsWith("/bluez-" & BluezVersion & ".tar.xz")
    check spec.hashHex == BluezSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("bluezSource")
    check versions.len == 1
    check versions[0].version == BluezVersion
    check versions[0].sourceRevision == BluezVersion
    check versions[0].sourceUrl == BluezSourceUrl
    check versions[0].sourceRepository == BluezSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("bluezSource") ==
      @BluezNativeBuildDeps
    check registeredBuildDeps("bluezSource") == @BluezBuildDeps
    check registeredRuntimeDeps("bluezSource") == @BluezRuntimeDeps
    check "ell >=0.39" in registeredBuildDeps("bluezSource")

  test "takes the CUPS backend directory from the catalog's CUPS":
    check "--enable-cups" in BluezConfigureOptions
    check "cups" in registeredBuildDeps("bluezSource")
    check "cups" notin registeredRuntimeDeps("bluezSource")

  test "installs units, D-Bus policy and udev files under its own /usr":
    resetBuildActionRegistry()
    buildBluezSourcePackage()
    let script = configureScript()
    check "../src/configure --prefix=/usr" in script
    for option in BluezConfigureOptions:
      check option in script
    check "--with-systemdsystemunitdir=/usr/lib/systemd/system" in script
    check "--with-dbusconfdir=/usr/share" in script
    check "--with-dbussystembusdir=/usr/share/dbus-1/system-services" in script
    check "--with-udevdir=/usr/lib/udev" in script
    check "--sysconfdir=/etc" in script
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "builds without docutils":
    check "--disable-manpages" in BluezConfigureOptions

  test "the experimental configurable is registered and off by default":
    check BluezExperimentalConfigKey in registeredConfigKeys()
    check readConfigurable[bool](BluezExperimentalConfigKey) == false
    check not bluezExperimentalRequested()
    check bluezConfigureOptions(false) == @BluezConfigureOptions
    resetBuildActionRegistry()
    buildBluezSourcePackage()
    check "--enable-experimental" notin configureScript()

  test "overriding the configurable enables the experimental features":
    setConfigurable[bool](BluezExperimentalConfigKey, true)
    try:
      check bluezExperimentalRequested()
      resetBuildActionRegistry()
      buildBluezSourcePackage()
      check "--enable-experimental" in configureScript()
    finally:
      resetConfigurable(BluezExperimentalConfigKey)
    check not bluezExperimentalRequested()

  test "installs the built but uninstalled diagnostic tools":
    resetBuildActionRegistry()
    buildBluezSourcePackage()
    let script = postInstallScript()
    check BluezExtraToolsCommand in script
    check "REPRO_AUTOTOOLS_INSTALL_ROOT" in script
    check "build/tools/*" in BluezExtraToolsCommand
    check "[ ! -x build/tools/btmgmt ]" in BluezExtraToolsCommand
    check "exit 1" in BluezExtraToolsCommand

  test "publishes the client and the library":
    let artifacts = registeredArtifacts("bluezSource")
    check artifacts.mapIt(it.artifactName) == @["bluetoothctl", "libBluetooth"]
    check artifacts[0].kind == dakExecutable
    check artifacts[1].kind == dakLibrary
    for artifact in artifacts:
      check artifact.packageName == "bluezSource"
