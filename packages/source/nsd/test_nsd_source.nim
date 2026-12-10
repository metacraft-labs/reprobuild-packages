## Interface and configure-switch tests for the NSD source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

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
    # The environment arm's prefix, then the from-source openssl recipe's
    # install tree, then /usr: the first that holds OpenSSL's headers.
    let ssl = options.filterIt(it.startsWith("--with-ssl="))
    check ssl.len == 1
    let prefixAt = ssl[0].find("\"${DEP_OPENSSL_PREFIX:-}\"")
    let rootAt = ssl[0].find("\"${DEP_OPENSSL_ROOT:-}/usr\"")
    check prefixAt >= 0
    check rootAt > prefixAt
    check "include/openssl/ssl.h" in ssl[0]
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

  test "names the pid file instead of probing the build host":
    check "--with-pidfile=/run/nsd/nsd.pid" in nsdConfigureOptions()

  test "hands every switch to configure":
    resetBuildActionRegistry()
    buildNsdSourcePackage()
    let script = configureScript()
    check script.len > 0
    for option in nsdConfigureOptions():
      check option in script

  test "configure sees the from-source openssl recipe's install tree":
    resetBuildActionRegistry()
    buildNsdSourcePackage()
    var names: seq[string]
    for action in registeredBuildActions():
      for arg in action.call.arguments:
        if "--without-libevent" in arg.encodedValue:
          names = action.env.mapIt(it[0])
    check "DEP_OPENSSL_ROOT" in names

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
