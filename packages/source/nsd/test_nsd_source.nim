## Interface and configure-switch tests for the NSD source recipe.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl

import ../source_recipe_paths
import ./repro

const RecipeRootEnv = "REPROBUILD_RECIPE_ROOT"

template withRecipeRootEnv(body: untyped) =
  ## Outside provider mode the engine roots `DEP_<name>_ROOT` at this
  ## checkout, while `sourceRecipeRoot()` falls back to the installed
  ## catalog. Pin the recipe root to this checkout, as a provider run does.
  let oldSet = existsEnv(RecipeRootEnv)
  let oldValue = getEnv(RecipeRootEnv)
  putEnv(RecipeRootEnv, currentSourcePath.parentDir.parentDir)
  try:
    body
  finally:
    if oldSet:
      putEnv(RecipeRootEnv, oldValue)
    else:
      delEnv(RecipeRootEnv)

proc configureScript(): string =
  ## The shell text of the configure action, which carries the switches.
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if "--without-libevent" in arg.encodedValue:
        return arg.encodedValue
  ""

suite "nsdSource source recipe":
  test "pins the published release tarball":
    let spec = registeredFetchSpec("nsdSource")
    check spec.url == "https://nlnetlabs.nl/downloads/nsd/nsd-4.15.4.tar.gz"
    check spec.hashHex ==
      "74a095fdb774a157c8aec9009e440fc3d2ba94c4372ae9ed86588c1719d1df2f"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("nsdSource")
    check versions.len == 1
    check versions[0].version == NsdVersion
    check versions[0].sourceRevision == "NSD_4_15_4_REL"

  test "builds against OpenSSL and nothing else":
    check registeredAuthoredNativeBuildDeps("nsdSource") == @NsdNativeBuildDeps
    # configure refuses to run without pkg-config, whatever is enabled.
    check "pkg-config" in NsdNativeBuildDeps
    check registeredBuildDeps("nsdSource") == @NsdLibraryDeps
    check registeredRuntimeDeps("nsdSource") == @NsdLibraryDeps

  test "uses the built-in event loop and the declared OpenSSL":
    let options = nsdConfigureOptions()
    check "--without-libevent" in options
    check options.filterIt(it.contains("libevent")) == @["--without-libevent"]
    # One prefix, the from-source openssl recipe's install tree, fixed when
    # the graph is built: no configure-time probe and no host fallback.
    let ssl = options.filterIt(it.startsWith("--with-ssl="))
    check ssl == @["--with-ssl=" & sourcePackageInstallRoot("openssl") & "/usr"]
    check ssl == @["--with-ssl=" & nsdOpensslPrefix()]
    # dnstap and systemd would need libraries this recipe does not declare.
    check "--disable-dnstap" in options
    check "--disable-systemd" in options

  test "mirrors Nixpkgs' options with its defaults":
    let options = nsdConfigureOptions()
    for switch in ["--disable-bind8-stats", "--disable-checking",
                   "--enable-ipv6", "--disable-mmap",
                   "--enable-minimal-responses", "--enable-nsec3",
                   "--disable-ratelimit", "--disable-recvmmsg",
                   "--disable-zone-stats",
                   "--with-nsd_conf_file=/etc/nsd/nsd.conf"]:
      check switch in options
    var custom = NsdDefaultOptions
    custom.ratelimit = true
    custom.bind8Stats = true
    let changed = nsdConfigureOptions(custom)
    check "--enable-ratelimit" in changed
    check "--enable-bind8-stats" in changed
    check "--disable-ratelimit" notin changed

  test "the options are configurables with Nixpkgs' defaults":
    let keys = registeredConfigKeys()
    for key in [NsdBind8StatsKey, NsdCheckingKey, NsdIpv6Key,
                NsdMinimalResponsesKey, NsdMmapKey, NsdNsec3Key,
                NsdRatelimitKey, NsdRecvmmsgKey, NsdZoneStatsKey,
                NsdConfigFileKey]:
      check key in keys
    check nsdRequestedOptions() == NsdDefaultOptions

  test "setting a configurable reaches configure":
    setConfigurable[bool](NsdRatelimitKey, true)
    setConfigurable[bool](NsdIpv6Key, false)
    setConfigurable[string](NsdConfigFileKey, "/srv/nsd/nsd.conf")
    try:
      resetBuildActionRegistry()
      buildNsdSourcePackage()
      let script = configureScript()
      checkpoint script
      check "--enable-ratelimit" in script
      check "--disable-ratelimit" notin script
      check "--disable-ipv6" in script
      check "--with-nsd_conf_file=/srv/nsd/nsd.conf" in script
    finally:
      resetConfigurable(NsdRatelimitKey)
      resetConfigurable(NsdIpv6Key)
      resetConfigurable(NsdConfigFileKey)
    resetBuildActionRegistry()
    buildNsdSourcePackage()
    check "--disable-ratelimit" in configureScript()

  test "names the pid file instead of probing the build host":
    check "--with-pidfile=/run/nsd/nsd.pid" in nsdConfigureOptions()

  test "hands every switch to configure":
    resetBuildActionRegistry()
    buildNsdSourcePackage()
    let script = configureScript()
    check script.len > 0
    for option in nsdConfigureOptions():
      check option in script

  test "configure is handed the from-source openssl recipe's install tree":
    resetBuildActionRegistry()
    buildNsdSourcePackage()
    let script = configureScript()
    checkpoint script
    check ("--with-ssl=" & sourcePackageInstallRoot("openssl") & "/usr") in
      script
    # Nothing in the configure line chooses among prefixes at run time.
    check "DEP_OPENSSL_PREFIX" notin script
    check "include/openssl/ssl.h" notin script
    check "--with-ssl=$(" notin script

  test "the same tree the engine exports as DEP_OPENSSL_ROOT":
    withRecipeRootEnv:
      resetBuildActionRegistry()
      buildNsdSourcePackage()
      var env: seq[(string, string)]
      for action in registeredBuildActions():
        for arg in action.call.arguments:
          if "--without-libevent" in arg.encodedValue:
            env = action.env
      var root = ""
      for (name, value) in env:
        if name == "DEP_OPENSSL_ROOT":
          root = value
      checkpoint $env.mapIt(it[0])
      check root.len > 0
      check root & "/usr" == nsdOpensslPrefix()
      check ("--with-ssl=" & root & "/usr") in configureScript()

  test "configures and builds in the source tree":
    # The Makefile sets no VPATH: from a separate build directory make cannot
    # see the lexer and parser sources the tarball ships.
    resetBuildActionRegistry()
    buildNsdSourcePackage()
    let script = configureScript()
    checkpoint script
    check "cd src &&" in script
    # An out-of-tree build starts by removing its build directory.
    check "rm -rf" notin script

  test "publishes the server and its tools":
    let artifacts = registeredArtifacts("nsdSource")
    check artifacts.mapIt(it.artifactName) ==
      @["nsd", "nsd-checkconf", "nsd-checkzone", "nsd-control"]
    for artifact in artifacts:
      check artifact.packageName == "nsdSource"
      check artifact.kind == dakExecutable
