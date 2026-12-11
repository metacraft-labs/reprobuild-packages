## Contract tests for the dnsmasq source recipe.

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

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "dnsmasqSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("dnsmasqSource")
    check spec.url ==
      "https://thekelleys.org.uk/dnsmasq/dnsmasq-2.93.tar.xz"
    check spec.hashHex == DnsmasqSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("dnsmasqSource")
    check versions.len == 1
    check versions[0].version == DnsmasqVersion
    check versions[0].sourceUrl == DnsmasqSourceUrl
    check versions[0].sourceRepository == DnsmasqSourceRepository

  test "declares the source dependency interface":
    check registeredAuthoredNativeBuildDeps("dnsmasqSource") ==
      @DnsmasqNativeBuildDeps
    check registeredBuildDeps("dnsmasqSource") == @DnsmasqBuildDeps
    check registeredRuntimeDeps("dnsmasqSource") == @DnsmasqBuildDeps

  test "compiles DNSSEC and D-Bus in by default":
    check readConfigurable[bool](DnsmasqWithDnssecConfigKey)
    check readConfigurable[bool](DnsmasqWithDbusConfigKey)
    check dnsmasqCopts() == "-DHAVE_DNSSEC -DHAVE_DBUS"
    check dnsmasqCopts(withDnssec = false) == "-DHAVE_DBUS"
    check dnsmasqCopts(withDnssec = false, withDbus = false) == ""

  test "passes the same variables to the build and the install":
    # `install` depends on `all` and rebuilds when COPTS differ, so a
    # variable missing from either invocation would silently drop a feature.
    resetBuildActionRegistry()
    buildDnsmasqSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in dnsmasqMakeVars():
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    check "BINDIR=/usr/bin" in dnsmasqMakeVars()

  test "installs the DNSSEC trust anchors and the D-Bus policy":
    var anchors, policy = false
    for action in registeredBuildActions():
      let argv = action.call.arguments.mapIt(it.encodedValue).join(" ")
      if DnsmasqInstallTrustAnchors in argv:
        anchors = true
      if DnsmasqInstallDbusPolicy in argv:
        policy = true
    check anchors
    check policy
    check "dbus/dnsmasq.conf" in DnsmasqInstallDbusPolicy
    check "usr/share/dbus-1/system.d/dnsmasq.conf" in
      DnsmasqInstallDbusPolicy

  test "installs the D-Bus policy only with D-Bus on":
    check dnsmasqPostInstallCommands() ==
      @[DnsmasqInstallTrustAnchors, DnsmasqInstallDbusPolicy]
    check dnsmasqPostInstallCommands(withDbus = false) ==
      @[DnsmasqInstallTrustAnchors]

  test "publishes the daemon":
    let artifacts = registeredArtifacts("dnsmasqSource")
    check artifacts.mapIt(it.artifactName) == @["dnsmasq"]
    check artifacts[0].kind == dakExecutable
