## Contract tests for the cronie source recipe: the release pin, the
## dependency interface, the source patch, the configure flags, the systemd
## unit and the published commands. They inspect the registered graph; they
## do not build the package.

import std/[algorithm, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro as cronieRecipe
import ../../interfaces/cronie/repro as cronieInterface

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

proc executables(packageName: string): seq[string] =
  for artifact in registeredArtifacts(packageName):
    if artifact.kind == dakExecutable:
      result.add(artifact.artifactName)
  result.sort()

suite "cronieSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("cronieSource")
    check spec.url == CronieSourceUrl
    check spec.url.startsWith(CronieSourceRepository &
      "/releases/download/" & CronieSourceRevision & "/")
    check spec.hashHex == CronieSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("cronieSource")
    check versions.len == 1
    check versions[0].version == CronieVersion
    check versions[0].sourceRevision == CronieSourceRevision
    check versions[0].sourceUrl == CronieSourceUrl
    check versions[0].sourceRepository == CronieSourceRepository

  test "builds against the catalog's pam":
    check registeredAuthoredNativeBuildDeps("cronieSource") ==
      @CronieNativeBuildDeps
    check registeredBuildDeps("cronieSource") == @CronieBuildDeps
    check registeredRuntimeDeps("cronieSource") == @CronieBuildDeps

  test "patches the C23 prototype, then configures with PAM and inotify":
    resetBuildActionRegistry()
    buildCronieSourcePackage()
    let script = shellScript("../src/configure ")
    check script.startsWith("set -e; " & CronieSourcePatches.join("; ") & "; ")
    check script.endsWith("../src/configure --prefix=/usr " &
      CronieConfigureOptions.join(" ") & " && : > .repro-configure.stamp")
    for flag in ["--with-pam", "--without-selinux", "--without-audit",
                 "--with-inotify", "--with-editor=/usr/bin/vi"]:
      check flag in CronieConfigureOptions

  test "installs upstream's unit as cronie.service":
    resetBuildActionRegistry()
    buildCronieSourcePackage()
    let script = shellScript("REPRO_AUTOTOOLS_INSTALL_ROOT")
    check ("( " & CroniePostInstallCommands[0] & " );") in script
    check "./src/contrib/cronie.systemd " &
      "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/lib/systemd/system/cronie.service\"" in
      script

  test "publishes the four commands of the canonical interface":
    check executables("cronieSource") == sorted(@CronieCommands)
    check executables("cronie") == executables("cronieSource")
    for artifact in registeredArtifacts("cronieSource"):
      check artifact.packageName == "cronieSource"
