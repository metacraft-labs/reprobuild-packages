## Contract tests for the ldns source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc configureScripts(): seq[string] =
  for action in registeredBuildActions():
    let argv = action.call.arguments.mapIt(it.encodedValue).join(" ")
    if "/configure " in argv:
      result.add(argv)

suite "ldnsSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("ldnsSource")
    check spec.url == LdnsSourceUrl
    check spec.url ==
      "https://nlnetlabs.nl/downloads/ldns/ldns-1.9.2.tar.gz"
    check spec.hashHex == LdnsSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("ldnsSource")
    check versions.len == 1
    check versions[0].version == LdnsVersion
    check versions[0].sourceUrl == LdnsSourceUrl
    check versions[0].sourceRepository == LdnsSourceRepository

  test "declares the source dependency interface":
    check registeredAuthoredNativeBuildDeps("ldnsSource") ==
      @LdnsNativeBuildDeps
    check registeredBuildDeps("ldnsSource") == @LdnsBuildDeps
    check registeredRuntimeDeps("ldnsSource") == @LdnsBuildDeps

  test "builds drill and the examples by default, against OpenSSL":
    check LdnsWithDrillConfigKey in registeredConfigKeys()
    check LdnsWithExamplesConfigKey in registeredConfigKeys()
    check readConfigurable[bool](LdnsWithDrillConfigKey)
    check readConfigurable[bool](LdnsWithExamplesConfigKey)
    let opts = ldnsConfigureOptions()
    check "--with-drill" in opts
    check "--with-examples" in opts
    check "--disable-gost" in opts
    check "--disable-static" in opts
    check "--sysconfdir=/etc" in opts
    check opts.anyIt(it.startsWith("--with-ssl="))

  test "the configuration values turn drill and the examples off":
    let opts = ldnsConfigureOptions(withDrill = false, withExamples = false)
    check "--without-drill" in opts
    check "--without-examples" in opts
    check "--with-drill" notin opts

  test "runs the release's configure script":
    resetBuildActionRegistry()
    buildLdnsSourcePackage()
    let scripts = configureScripts()
    check scripts.len == 1
    for opt in ldnsConfigureOptions():
      check opt in scripts[0]

  test "publishes the library and drill":
    let artifacts = registeredArtifacts("ldnsSource")
    check artifacts.mapIt(it.artifactName) == @["libLdns", "drill"]
    check artifacts[0].kind == dakLibrary
    check artifacts[1].kind == dakExecutable
