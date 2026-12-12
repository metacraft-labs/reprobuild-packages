## Contract tests for the unbound source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc configureScripts(): seq[string] =
  for action in registeredBuildActions():
    let argv = action.call.arguments.mapIt(it.encodedValue).join(" ")
    if "/configure " in argv:
      result.add(argv)

suite "unboundSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("unboundSource")
    check spec.url ==
      "https://nlnetlabs.nl/downloads/unbound/unbound-1.26.3.tar.gz"
    check spec.hashHex == UnboundSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("unboundSource")
    check versions.len == 1
    check versions[0].version == UnboundVersion
    check versions[0].sourceUrl == UnboundSourceUrl
    check versions[0].sourceRepository == UnboundSourceRepository

  test "declares the source dependency interface":
    check registeredAuthoredNativeBuildDeps("unboundSource") ==
      @UnboundNativeBuildDeps
    check registeredBuildDeps("unboundSource") == @UnboundBuildDeps
    check registeredRuntimeDeps("unboundSource") == @UnboundBuildDeps
    # An out-of-tree configure regenerates the configuration lexer and
    # parser, so both generators are build tools.
    check "flex" in UnboundNativeBuildDeps
    check "bison" in UnboundNativeBuildDeps
    # The mini-event loop replaces libevent; neither it nor a second
    # crypto library is a dependency.
    for dep in registeredBuildDeps("unboundSource"):
      check not dep.startsWith("libevent")
      check not dep.startsWith("nettle")

  test "configures OpenSSL, expat and the built-in event loop":
    let opts = unboundConfigureOptions()
    check "--without-libevent" in opts
    check "--disable-static" in opts
    check "--sysconfdir=/etc" in opts
    check "--sbindir=/usr/bin" in opts
    check opts.anyIt(it.startsWith("--with-ssl=") and "openssl" in it)
    check opts.anyIt(it.startsWith("--with-libexpat=") and "expat" in it)
    check "--disable-flto" notin opts
    check "--enable-subnet" notin opts
    check "--enable-tfo-client" notin opts

  test "the configuration values default as nixpkgs and switch flags":
    check readConfigurable[bool](UnboundWithLtoConfigKey)
    check not readConfigurable[bool](UnboundEnableSubnetConfigKey)
    check not readConfigurable[bool](UnboundEnableTfoConfigKey)
    let opts = unboundConfigureOptions(withLto = false, enableSubnet = true,
                                       enableTfo = true)
    check "--disable-flto" in opts
    check "--enable-subnet" in opts
    check "--enable-tfo-client" in opts
    check "--enable-tfo-server" in opts

  test "runs configure, then strips dependency paths from config.h":
    resetBuildActionRegistry()
    buildUnboundSourcePackage()
    let scripts = configureScripts()
    check scripts.len == 1
    for opt in unboundConfigureOptions():
      check opt in scripts[0]
    check UnboundPostConfigure in scripts[0]

  test "publishes the library, the daemon and its tools":
    let artifacts = registeredArtifacts("unboundSource")
    check artifacts.mapIt(it.artifactName) ==
      @["libUnbound"] & @UnboundExecutables
    check artifacts[0].kind == dakLibrary
    for artifact in artifacts[1 .. ^1]:
      check artifact.kind == dakExecutable
