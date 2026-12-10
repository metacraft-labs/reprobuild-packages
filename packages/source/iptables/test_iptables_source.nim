## Interface and graph-shape tests for the iptables source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc actionArgv(action: BuildActionDef): seq[string] =
  for arg in action.call.arguments:
    if arg.name == "argv" and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc scriptOf(commandStatsId: string): string =
  ## The `sh -c` body of the action with this stats id.
  for action in registeredBuildActions():
    if action.commandStatsId == commandStatsId:
      return action.actionArgv()[2]
  raise newException(ValueError, commandStatsId & " action not found")

proc configureSuffix(options: openArray[string]): string =
  "../src/configure --prefix=/usr " & options.join(" ") &
    " && : > .repro-configure.stamp"

proc rebuild() =
  resetBuildActionRegistry()
  buildIptablesSourcePackage()

suite "iptablesSource source recipe":
  test "pins the netfilter.org release tarball":
    let spec = registeredFetchSpec("iptablesSource")
    check spec.url == IptablesSourceUrl
    check spec.url.startsWith(
      "https://www.netfilter.org/projects/iptables/files/")
    check spec.url.endsWith("/iptables-" & IptablesVersion & ".tar.xz")
    check spec.hashHex == IptablesSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("iptablesSource")
    check versions.len == 1
    check versions[0].version == IptablesVersion
    check versions[0].sourceRevision == "v" & IptablesVersion
    check versions[0].sourceUrl == IptablesSourceUrl
    check versions[0].sourceRepository == IptablesSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("iptablesSource") ==
      @IptablesNativeBuildDeps
    check registeredBuildDeps("iptablesSource") == @IptablesBuildDeps
    check registeredRuntimeDeps("iptablesSource") == @IptablesRuntimeDeps

  test "nftablesCompat is a declared configurable, on by default":
    check IptablesNftablesCompatConfigKey in registeredConfigKeys()
    check readConfigurable[bool](IptablesNftablesCompatConfigKey) == true
    check nftablesCompatRequested()

  test "the default build configures both backends and no host probes":
    rebuild()
    let script = scriptOf("autotools_package.configure")
    check script.endsWith(configureSuffix(IptablesBaseConfigureOptions))
    check "--disable-nftables" notin script
    # Every library this catalog does not carry is switched off explicitly,
    # so configure cannot pick one up from the host.
    for flag in ["--disable-bpf-compiler", "--disable-nfsynproxy",
                 "--disable-libnfnetlink", "--disable-connlabel"]:
      check flag in script
    for flag in ["--enable-devel", "--enable-libipq", "--disable-static"]:
      check flag in script
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "the default install points the plain names at the nftables backend":
    rebuild()
    let cleanup = scriptOf("autotools_package.la_cleanup")
    check iptablesNftLinksCommand() in cleanup
    check ("for n in " & IptablesPlainNames.join(" ") & "; ") in
      iptablesNftLinksCommand()
    check "ln -sf xtables-nft-multi \"$n\"" in iptablesNftLinksCommand()
    check iptablesNftLinksCommand().startsWith(
      "cd \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/sbin\"")

  test "turning nftablesCompat off builds the legacy backend only":
    check iptablesConfigureOptions(nftablesCompat = false) ==
      @IptablesBaseConfigureOptions & @["--disable-nftables"]
    check iptablesPostInstallCommands(nftablesCompat = false).len == 0
    setConfigurable[bool](IptablesNftablesCompatConfigKey, false)
    try:
      check not nftablesCompatRequested()
      rebuild()
      check scriptOf("autotools_package.configure").endsWith(
        configureSuffix(iptablesConfigureOptions(nftablesCompat = false)))
      check "xtables-nft-multi" notin scriptOf("autotools_package.la_cleanup")
    finally:
      resetConfigurable(IptablesNftablesCompatConfigKey)
    check nftablesCompatRequested()

  test "publishes both front ends and the shared libraries":
    let artifacts = registeredArtifacts("iptablesSource")
    check artifacts.mapIt(it.artifactName).len == 4
    for art in artifacts:
      check art.packageName == "iptablesSource"
      case art.artifactName
      of "xtablesNftMulti", "xtablesLegacyMulti":
        check art.kind == dakExecutable
      of "libXtables", "libIpq":
        check art.kind == dakLibrary
      else:
        check false

  test "requires the libnftnl and libmnl releases configure checks for":
    let deps = registeredBuildDeps("iptablesSource")
    check "libnftnl >=1.2.6" in deps
    check "libmnl >=1.0" in deps
    check "pkg-config" in registeredAuthoredNativeBuildDeps("iptablesSource")
