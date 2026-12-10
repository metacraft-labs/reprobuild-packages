## Interface, configurable and graph-shape tests for the CUPS source recipe.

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

proc configureScript(): string =
  ## The `sh -c` body of the out-of-tree configure action.
  for action in registeredBuildActions():
    for argument in action.call.arguments:
      if argument.name == "argv" and "/configure " in argument.encodedValue:
        return argument.encodedValue.split('\x1f')[^1]
  raise newException(ValueError, "configure action not found")

proc installVars(): seq[string] =
  for action in registeredBuildActions():
    if action.call.packageName == "make" and
        action.argByName("targets").encodedValues() == @["install"]:
      return action.argByName("vars").encodedValues()
  raise newException(ValueError, "make install action not found")

suite "cupsSource source recipe":
  test "pins the OpenPrinting release asset":
    let spec = registeredFetchSpec("cupsSource")
    check spec.url == CupsSourceUrl
    check spec.url.startsWith(CupsSourceRepository & "/releases/download/v")
    check spec.url.endsWith("/cups-" & CupsVersion & "-source.tar.gz")
    check spec.hashHex == CupsSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("cupsSource")
    check versions.len == 1
    check versions[0].version == CupsVersion
    check versions[0].sourceRevision == "v" & CupsVersion
    check versions[0].sourceUrl == CupsSourceUrl
    check versions[0].sourceRepository == CupsSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("cupsSource") ==
      @CupsNativeBuildDeps
    check registeredBuildDeps("cupsSource") == @CupsBuildDeps
    check registeredRuntimeDeps("cupsSource") == @CupsBuildDeps

  test "installs units and D-Bus policy under its own /usr":
    resetBuildActionRegistry()
    buildCupsSourcePackage()
    let script = configureScript()
    check "../src/configure --prefix=/usr" in script
    for option in CupsConfigureOptions:
      check option in script
    check "--with-systemd=/usr/lib/systemd/system" in script
    check "--with-ondemand=systemd" in script
    check "--with-dbusdir=/usr/share/dbus-1" in script
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "does not read users, groups or paths from the build host":
    for option in ["--libdir=/usr/lib", "--with-cups-user=lp",
        "--with-cups-group=lp", "--with-system-groups=lpadmin",
        "--with-pam-module=unix", "--with-rcdir=no", "--with-xinetd=no",
        "--with-dnssd=no", "--with-tls=gnutls",
        "ac_cv_path_XDGOPEN=xdg-open"]:
      check option in CupsConfigureOptions
    resetBuildActionRegistry()
    buildCupsSourcePackage()
    check "PAMDIR=/etc/pam.d" in installVars()

  test "keeps the socket when the service stops":
    resetBuildActionRegistry()
    buildCupsSourcePackage()
    let script = configureScript()
    for patch in CupsSourcePatches:
      check patch in script
      check script.find(patch) < script.find("../src/configure")
    check "cups.socket.in" in CupsSourcePatches[0]

  test "the libusb configurable is registered and on by default":
    check CupsLibusbConfigKey in registeredConfigKeys()
    check readConfigurable[bool](CupsLibusbConfigKey)
    check cupsLibusbRequested()
    resetBuildActionRegistry()
    buildCupsSourcePackage()
    check "--enable-libusb" in configureScript()
    check "--disable-libusb" notin configureScript()

  test "overriding the configurable selects the usblp backend":
    setConfigurable[bool](CupsLibusbConfigKey, false)
    try:
      check not cupsLibusbRequested()
      resetBuildActionRegistry()
      buildCupsSourcePackage()
      check "--disable-libusb" in configureScript()
      check "--enable-libusb" notin configureScript()
    finally:
      resetConfigurable(CupsLibusbConfigKey)
    check cupsLibusbRequested()

  test "publishes the scheduler, a client and the library":
    let artifacts = registeredArtifacts("cupsSource")
    check artifacts.mapIt(it.artifactName) == @["cupsd", "lpstat", "libCups"]
    check artifacts.mapIt(it.kind) ==
      @[dakExecutable, dakExecutable, dakLibrary]
    for artifact in artifacts:
      check artifact.packageName == "cupsSource"
