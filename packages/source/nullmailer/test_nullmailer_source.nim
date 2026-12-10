## Interface and graph-shape tests for the nullmailer source recipe, and a
## check that a present build output has TLS in its `smtp` module.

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

proc postInstallAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        NullmailerPostInstallCommands[0] in argv[2]:
      return action
  raise newException(ValueError, "post-install action not found")

suite "nullmailerSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("nullmailerSource")
    check spec.url == NullmailerSourceUrl
    check spec.url ==
      "https://untroubled.org/nullmailer/archive/nullmailer-2.2.tar.gz"
    check spec.hashHex == NullmailerSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("nullmailerSource")
    check versions.len == 1
    check versions[0].version == NullmailerVersion
    check versions[0].sourceRevision == "2.2"
    check versions[0].sourceUrl == NullmailerSourceUrl
    check versions[0].sourceRepository == NullmailerSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("nullmailerSource") ==
      @NullmailerNativeBuildDeps
    check registeredBuildDeps("nullmailerSource") == @NullmailerBuildDeps
    check registeredRuntimeDeps("nullmailerSource") == @NullmailerRuntimeDeps

  test "the tls configurable is registered and defaults to on":
    check NullmailerTlsConfigKey in registeredConfigKeys()
    check readConfigurable[bool](NullmailerTlsConfigKey)

  test "configure uses the system paths and enables TLS":
    resetBuildActionRegistry()
    buildNullmailerSourcePackage()
    let argv = configureAction().argValues("argv")
    check argv[2].contains("../src/configure --prefix=/usr " &
      nullmailerConfigureOptions().join(" "))
    check nullmailerConfigureOptions() ==
      @["--sysconfdir=/etc", "--localstatedir=/var", "--enable-tls"]

  test "turning tls off disables it explicitly":
    setConfigurable[bool](NullmailerTlsConfigKey, false)
    try:
      resetBuildActionRegistry()
      buildNullmailerSourcePackage()
      let argv = configureAction().argValues("argv")
      check "--disable-tls" in argv[2]
      check "--enable-tls" notin argv[2]
    finally:
      resetConfigurable(NullmailerTlsConfigKey)

  test "the install tree leaves out the spool and configuration":
    resetBuildActionRegistry()
    buildNullmailerSourcePackage()
    let script = postInstallAction().argValues("argv")[2]
    check "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/etc\"" in script
    check "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/var\"" in script

  test "publishes the user and daemon programs":
    resetBuildActionRegistry()
    buildNullmailerSourcePackage()
    let artifacts = registeredArtifacts("nullmailerSource")
    check artifacts.mapIt(it.artifactName) == @[
      "nullmailer-inject", "nullmailer-smtpd", "nullmailer-dsn", "mailq",
      "sendmail", "nullmailer-queue", "nullmailer-send"]
    for artifact in artifacts:
      check artifact.packageName == "nullmailerSource"
      check artifact.kind == dakExecutable

suite "nullmailer build output":
  test "a present build output installs its programs with TLS":
    let usr = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr"
    if not fileExists(usr / "sbin" / "nullmailer-send"):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/nullmailer` first")
    else:
      for name in ["nullmailer-inject", "nullmailer-smtpd", "nullmailer-dsn",
                   "mailq"]:
        check fileExists(usr / "bin" / name)
      for name in ["sendmail", "nullmailer-queue", "nullmailer-send"]:
        check fileExists(usr / "sbin" / name)
      let smtp = usr / "libexec" / "nullmailer" / "smtp"
      check fileExists(smtp)
      check fileExists(usr / "libexec" / "nullmailer" / "qmqp")
      # nullmailer's programs print no version; `--help` lists the
      # options, and the TLS ones exist only in a TLS build.
      let help = uncontrolledExecCmdEx(quoteShell(smtp) & " --help")
      check help.exitCode == 0
      check "--starttls" in help.output
      check not dirExists(usr.parentDir / "var")
      check not dirExists(usr.parentDir / "etc")
