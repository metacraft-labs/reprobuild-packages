## Interface and graph-shape tests for the mini_httpd source recipe.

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

suite "miniHttpdSource source recipe":
  test "pins ACME Labs' 1.30 release tarball":
    let spec = registeredFetchSpec("miniHttpdSource")
    check spec.url == MiniHttpdSourceUrl
    check spec.url == "https://acme.com/software/mini_httpd/mini_httpd-1.30.tar.gz"
    check spec.hashHex == MiniHttpdSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("miniHttpdSource")
    check versions.len == 1
    check versions[0].version == MiniHttpdVersion
    check versions[0].sourceRevision == MiniHttpdVersion
    check versions[0].sourceUrl == MiniHttpdSourceUrl
    check versions[0].sourceRepository == MiniHttpdHomepage

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("miniHttpdSource") ==
      @MiniHttpdNativeBuildDeps
    check registeredBuildDeps("miniHttpdSource") == @MiniHttpdBuildDeps
    check registeredRuntimeDeps("miniHttpdSource") == @MiniHttpdBuildDeps

  test "registers TLS as a configurable that defaults to on":
    check MiniHttpdTlsKey in registeredConfigKeys()
    check readConfigurable[bool](MiniHttpdTlsKey) == true

  test "renders the make variables for each TLS choice":
    check miniHttpdMakeVars() ==
      @["CC=gcc", "SSL_DEFS=-DUSE_SSL", "SSL_LIBS=-lssl -lcrypto"]
    check miniHttpdMakeVars(tls = false) == @["CC=gcc"]
    for value in miniHttpdMakeVars():
      # The headers and libraries come through the dependencies' search
      # paths, never from a host tree.
      check not value.startsWith("SSL_TREE=")
      check not value.startsWith("SSL_INC=")

  test "drives upstream's Makefile with a DESTDIR-relative install":
    resetBuildActionRegistry()
    buildMiniHttpdSourcePackage()
    let actions = makeActions()
    var builds, installs = 0
    for action in actions:
      let vars = action.argByName("vars").encodedValues()
      for value in miniHttpdMakeVars():
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
        for value in MiniHttpdInstallMakeVars:
          check value notin vars
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
        for value in MiniHttpdInstallMakeVars:
          check value in vars
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the server and htpasswd":
    let artifacts = registeredArtifacts("miniHttpdSource")
    check artifacts.mapIt(it.artifactName) == @["mini_httpd", "htpasswd"]
    for artifact in artifacts:
      check artifact.packageName == "miniHttpdSource"
      check artifact.kind == dakExecutable
