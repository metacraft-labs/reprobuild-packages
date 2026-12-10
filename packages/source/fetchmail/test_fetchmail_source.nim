## Interface and graph-shape tests for the fetchmail source recipe, and a
## check that a present build output reports TLS.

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
        FetchmailPostInstallCommands[0] in argv[2]:
      return action
  raise newException(ValueError, "post-install action not found")

suite "fetchmailSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("fetchmailSource")
    check spec.url == FetchmailSourceUrl
    check spec.url == "https://downloads.sourceforge.net/project/fetchmail/" &
      "branch_6.6/fetchmail-6.6.10.tar.xz"
    check spec.hashHex == FetchmailSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("fetchmailSource")
    check versions.len == 1
    check versions[0].version == FetchmailVersion
    check versions[0].sourceRevision == "6.6.10"
    check versions[0].sourceUrl == FetchmailSourceUrl
    check versions[0].sourceRepository == FetchmailSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("fetchmailSource") ==
      @FetchmailNativeBuildDeps
    check registeredBuildDeps("fetchmailSource") == @FetchmailBuildDeps
    check registeredRuntimeDeps("fetchmailSource") == @FetchmailRuntimeDeps
    # The tarball carries the generated parser; nothing regenerates it.
    for tool in ["flex", "bison", "autoconf", "automake", "python3"]:
      check tool notin registeredNativeBuildDeps("fetchmailSource")

  test "configure takes OpenSSL from pkg-config and names the host probes":
    resetBuildActionRegistry()
    buildFetchmailSourcePackage()
    let argv = configureAction().argValues("argv")
    check argv[2].contains("../src/configure --prefix=/usr " &
      FetchmailConfigureOptions.join(" "))
    for flag in ["--with-ssl=openssl", "--disable-rpath", "--without-hesiod",
                 "--enable-nls", "PYTHON=:"]:
      check flag in FetchmailConfigureOptions

  test "the install tree leaves out the fetchmailconf launcher":
    resetBuildActionRegistry()
    buildFetchmailSourcePackage()
    let script = postInstallAction().argValues("argv")[2]
    check "/usr/bin/fetchmailconf\"" in script
    check "/usr/share/man/man1/fetchmailconf.1\"" in script

  test "publishes fetchmail":
    resetBuildActionRegistry()
    buildFetchmailSourcePackage()
    let artifacts = registeredArtifacts("fetchmailSource")
    check artifacts.mapIt(it.artifactName) == @["fetchmail"]
    for artifact in artifacts:
      check artifact.packageName == "fetchmailSource"
      check artifact.kind == dakExecutable

suite "fetchmail build output":
  test "a present build output reports its version and TLS":
    let usr = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr"
    if not fileExists(usr / "bin" / "fetchmail"):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/fetchmail` first")
    else:
      let home = getTempDir() / "fetchmail-version-home"
      createDir(home)
      try:
        let run = uncontrolledExecCmdEx("env LC_ALL=C HOME=" &
          quoteShell(home) & " FETCHMAILHOME=" & quoteShell(home) & " " &
          quoteShell(usr / "bin" / "fetchmail") & " --version")
        check run.exitCode == 0
        # As root, a warning line on stderr comes before the banner.
        let banner = run.output.splitLines().filterIt(
          it.startsWith("This is fetchmail release "))
        check banner.len == 1
        if banner.len == 1:
          check banner[0].startsWith("This is fetchmail release " &
            FetchmailVersion & "+")
          # configure leaves TLS out when it cannot find OpenSSL.
          check "+TLS" in banner[0]
        check "Compiled with SSL library" in run.output
      finally:
        removeDir(home)
      check not fileExists(usr / "bin" / "fetchmailconf")
      check fileExists(usr / "share" / "man" / "man1" / "fetchmail.1")
