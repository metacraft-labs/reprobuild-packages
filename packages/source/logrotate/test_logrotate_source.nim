## Contract tests for the logrotate source recipe: the release pin, the
## dependency interface, the configure flags and the ``acl`` option, the
## files installed beside the program, and the published command. They
## inspect the registered graph; they do not build the package.

import std/[algorithm, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro as logrotateRecipe
import ../../interfaces/logrotate/repro as logrotateInterface

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc shellScript(marker: string): string =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and marker in argv[2]:
      return argv[2]
  raise newException(ValueError, "no sh -c action containing " & marker)

proc configureCommand(): string =
  shellScript("../src/configure ")

proc postInstallScript(): string =
  shellScript("REPRO_AUTOTOOLS_INSTALL_ROOT")

proc executables(packageName: string): seq[string] =
  for artifact in registeredArtifacts(packageName):
    if artifact.kind == dakExecutable:
      result.add(artifact.artifactName)
  result.sort()

proc expectedConfigure(flags: seq[string]): string =
  "../src/configure --prefix=/usr " & flags.join(" ") &
    " && : > .repro-configure.stamp"

suite "logrotateSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("logrotateSource")
    check spec.url == LogrotateSourceUrl
    check spec.url.startsWith(LogrotateSourceRepository &
      "/releases/download/" & LogrotateSourceRevision & "/")
    check spec.hashHex == LogrotateSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("logrotateSource")
    check versions.len == 1
    check versions[0].version == LogrotateVersion
    check versions[0].sourceRevision == LogrotateSourceRevision
    check versions[0].sourceUrl == LogrotateSourceUrl
    check versions[0].sourceRepository == LogrotateSourceRepository

  test "builds against the catalog's popt and libacl":
    check registeredAuthoredNativeBuildDeps("logrotateSource") ==
      @LogrotateNativeBuildDeps
    check registeredBuildDeps("logrotateSource") == @LogrotateBuildDeps
    check registeredRuntimeDeps("logrotateSource") == @LogrotateRuntimeDeps

  test "declares the acl configurable, on by default":
    check LogrotateAclConfigKey in registeredConfigKeys()
    check readConfigurable[bool](LogrotateAclConfigKey) == true
    check aclRequested()

  test "configures /usr/bin helpers, no SELinux, and ACLs":
    resetBuildActionRegistry()
    buildLogrotateSourcePackage()
    let flags = logrotateConfigureOptions(acl = true)
    check flags == @LogrotateConfigureOptions & @["--with-acl"]
    check configureCommand().endsWith(expectedConfigure(flags))

  test "overriding acl configures without it":
    setConfigurable[bool](LogrotateAclConfigKey, false)
    try:
      check not aclRequested()
      resetBuildActionRegistry()
      buildLogrotateSourcePackage()
      let flags = logrotateConfigureOptions(acl = false)
      check flags[^1] == "--without-acl"
      check configureCommand().endsWith(expectedConfigure(flags))
    finally:
      resetConfigurable(LogrotateAclConfigKey)
    check aclRequested()

  test "installs the systemd units and the default configuration":
    resetBuildActionRegistry()
    buildLogrotateSourcePackage()
    let script = postInstallScript()
    for command in LogrotatePostInstallCommands:
      check ("( " & command & " );") in script
    check "/usr/lib/systemd/system/logrotate.service\"" in script
    check "/usr/lib/systemd/system/logrotate.timer\"" in script
    check "/etc/logrotate.conf\"" in script

  test "publishes the logrotate command of the canonical interface":
    check executables("logrotateSource") == @["logrotate"]
    check executables("logrotate") == executables("logrotateSource")
