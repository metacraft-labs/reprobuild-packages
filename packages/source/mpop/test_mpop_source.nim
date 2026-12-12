## Interface and graph-shape tests for the mpop source recipe, and a check
## that a present build output uses GnuTLS.

import std/[os, sequtils, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

suite "mpopSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("mpopSource")
    check spec.url == MpopSourceUrl
    check spec.url == "https://marlam.de/mpop/releases/mpop-1.4.23.tar.xz"
    check spec.hashHex == MpopSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("mpopSource")
    check versions.len == 1
    check versions[0].version == MpopVersion
    check versions[0].sourceRevision == "mpop-1.4.23"
    check versions[0].sourceUrl == MpopSourceUrl
    check versions[0].sourceRepository == MpopSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("mpopSource") ==
      @MpopNativeBuildDeps
    check registeredBuildDeps("mpopSource") == @MpopBuildDeps
    check registeredRuntimeDeps("mpopSource") == @MpopRuntimeDeps

  test "the nls configurable is registered and defaults to on":
    check MpopNlsConfigKey in registeredConfigKeys()
    check readConfigurable[bool](MpopNlsConfigKey)

  test "configure selects GnuTLS and names every optional library":
    resetBuildActionRegistry()
    buildMpopSourcePackage()
    let argv = configureAction().argValues("argv")
    check argv[2].contains("../src/configure --prefix=/usr " &
      mpopConfigureOptions().join(" ") & " ")
    for flag in ["--with-tls=gnutls", "--without-libgsasl",
                 "--without-libidn", "--without-libsecret", "--enable-nls"]:
      check flag in mpopConfigureOptions()

  test "a configure without GnuTLS fails the build":
    resetBuildActionRegistry()
    buildMpopSourcePackage()
    let script = configureAction().argValues("argv")[2]
    check MpopTlsCheck == "grep -q '^#define HAVE_LIBGNUTLS 1' config.h"
    let tlsCheck = " && ( " & MpopTlsCheck & " )"
    check tlsCheck in script
    check script.find("../src/configure ") < script.find(tlsCheck)

  test "turning nls off disables the message catalogs":
    setConfigurable[bool](MpopNlsConfigKey, false)
    try:
      resetBuildActionRegistry()
      buildMpopSourcePackage()
      let argv = configureAction().argValues("argv")
      check "--disable-nls" in argv[2]
      check "--enable-nls" notin argv[2]
    finally:
      resetConfigurable(MpopNlsConfigKey)

  test "publishes mpop and mpopd":
    resetBuildActionRegistry()
    buildMpopSourcePackage()
    let artifacts = registeredArtifacts("mpopSource")
    check artifacts.mapIt(it.artifactName) == @["mpop", "mpopd"]
    for artifact in artifacts:
      check artifact.packageName == "mpopSource"
      check artifact.kind == dakExecutable

suite "mpop build output":
  test "a present build output reports its version and GnuTLS":
    let bin = currentSourcePath.parentDir / ".repro" / "output" / "install" /
      "usr" / "bin"
    if not fileExists(bin / "mpop"):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/mpop` first")
    else:
      let mpop = uncontrolledExecCmdEx(quoteShell(bin / "mpop") & " --version")
      check mpop.exitCode == 0
      check mpop.output.startsWith("mpop version " & MpopVersion & "\n")
      # configure builds without TLS when it cannot find GnuTLS.
      check "TLS/SSL library: GnuTLS" in mpop.output
      let mpopd = uncontrolledExecCmdEx(quoteShell(bin / "mpopd") &
        " --version")
      check mpopd.exitCode == 0
      check mpopd.output.startsWith("mpopd version " & MpopVersion & "\n")
