## Interface and graph-shape tests for the dnsmasq source recipe.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

proc prepareScript(): string =
  ## The `sh -c` body of the step that copies the source into the build
  ## tree (there is no configure script).
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      return action.argValues("argv")[2]
  raise newException(ValueError, "source preparation action not found")

proc rebuild() =
  resetBuildActionRegistry()
  buildDnsmasqSourcePackage()

suite "dnsmasqSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("dnsmasqSource")
    check spec.url == DnsmasqSourceUrl
    check spec.url.startsWith("https://thekelleys.org.uk/dnsmasq/")
    check spec.url.endsWith("/dnsmasq-" & DnsmasqVersion & ".tar.xz")
    check spec.hashHex == DnsmasqSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("dnsmasqSource")
    check versions.len == 1
    check versions[0].version == DnsmasqVersion
    check versions[0].sourceRevision == "v" & DnsmasqVersion
    check versions[0].sourceUrl == DnsmasqSourceUrl
    check versions[0].sourceRepository == DnsmasqSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("dnsmasqSource") ==
      @DnsmasqNativeBuildDeps
    check registeredBuildDeps("dnsmasqSource") == @DnsmasqBuildDeps
    check registeredRuntimeDeps("dnsmasqSource") == @DnsmasqRuntimeDeps

  test "dnssec and dbus are declared configurables, on by default":
    for key in [DnsmasqDnssecConfigKey, DnsmasqDbusConfigKey]:
      check key in registeredConfigKeys()
      check readConfigurable[bool](key) == true
    check dnssecRequested()
    check dbusRequested()

  test "drives the upstream Makefile without a configure step":
    rebuild()
    let expected = dnsmasqMakeVars()
    check expected == @["PREFIX=/usr", "COPTS=-DHAVE_DNSSEC -DHAVE_DBUS"]
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argValues("vars")
      for value in expected:
        check value in vars
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["repro_install"]:
        inc installs
        var destdir = false
        for value in vars:
          if value.startsWith("DESTDIR="):
            destdir = true
        check destdir
    check builds == 1
    check installs == 1
    check "/configure" notin prepareScript()
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "the install target adds the data files of the enabled features":
    rebuild()
    let command = dnsmasqInstallTargetCommand()
    check prepareScript().startsWith("set -e; " & command & "; ")
    check command.startsWith("printf '")
    check command.endsWith("' >> ./src/Makefile")
    check "repro_install: install\\n" in command
    check "\\t$(INSTALL) -Dm644 trust-anchors.conf " &
      "$(DESTDIR)$(PREFIX)/share/dnsmasq/trust-anchors.conf\\n" in command
    check "\\t$(INSTALL) -Dm644 dbus/dnsmasq.conf " &
      "$(DESTDIR)$(PREFIX)/share/dbus-1/system.d/dnsmasq.conf\\n" in command

  test "each configurable removes its macro and its data file":
    check dnsmasqMakeVars(dnssec = false) ==
      @["PREFIX=/usr", "COPTS=-DHAVE_DBUS"]
    check dnsmasqMakeVars(dbus = false) ==
      @["PREFIX=/usr", "COPTS=-DHAVE_DNSSEC"]
    check dnsmasqMakeVars(dnssec = false, dbus = false) == @["PREFIX=/usr"]
    check "trust-anchors" notin dnsmasqInstallTargetCommand(dnssec = false)
    check "dbus-1" notin dnsmasqInstallTargetCommand(dbus = false)

    setConfigurable[bool](DnsmasqDnssecConfigKey, false)
    setConfigurable[bool](DnsmasqDbusConfigKey, false)
    try:
      rebuild()
      for action in makeActions():
        let vars = action.argValues("vars")
        check "PREFIX=/usr" in vars
        for value in vars:
          check not value.startsWith("COPTS=")
      let command = dnsmasqInstallTargetCommand(dnssec = false, dbus = false)
      check prepareScript().startsWith("set -e; " & command & "; ")
      check "$(INSTALL)" notin command
    finally:
      resetConfigurable(DnsmasqDnssecConfigKey)
      resetConfigurable(DnsmasqDbusConfigKey)
    check dnssecRequested()
    check dbusRequested()

  test "publishes the daemon":
    let artifacts = registeredArtifacts("dnsmasqSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "dnsmasq"
    check artifacts[0].packageName == "dnsmasqSource"
    check artifacts[0].kind == dakExecutable
