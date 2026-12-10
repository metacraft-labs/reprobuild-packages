## Contract tests for the sysklogd source recipe: the release pin, the
## dependency interface, the configure flags and the published artifacts.
## They inspect the registered graph; they do not build the package.

import std/[algorithm, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro as sysklogdRecipe
import ../../interfaces/sysklogd/repro as sysklogdInterface

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureCommand(): string =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

proc executables(packageName: string): seq[string] =
  for artifact in registeredArtifacts(packageName):
    if artifact.kind == dakExecutable:
      result.add(artifact.artifactName)
  result.sort()

suite "sysklogdSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("sysklogdSource")
    check spec.url == SysklogdSourceUrl
    check spec.url.startsWith(SysklogdSourceRepository &
      "/releases/download/" & SysklogdSourceRevision & "/")
    check spec.hashHex == SysklogdSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sysklogdSource")
    check versions.len == 1
    check versions[0].version == SysklogdVersion
    check versions[0].sourceRevision == SysklogdSourceRevision
    check versions[0].sourceUrl == SysklogdSourceUrl
    check versions[0].sourceRepository == SysklogdSourceRepository

  test "needs a C toolchain and no libraries":
    check registeredAuthoredNativeBuildDeps("sysklogdSource") ==
      @SysklogdNativeBuildDeps
    check registeredBuildDeps("sysklogdSource").len == 0
    check registeredRuntimeDeps("sysklogdSource").len == 0

  test "configures FHS paths and the systemd unit directory":
    resetBuildActionRegistry()
    buildSysklogdSourcePackage()
    check configureCommand().endsWith("../src/configure --prefix=/usr " &
      SysklogdConfigureOptions.join(" ") & " && : > .repro-configure.stamp")
    check "--with-systemd=/usr/lib/systemd/system" in SysklogdConfigureOptions

  test "publishes syslogd, logger and libsyslog":
    check executables("sysklogdSource") == @["logger", "syslogd"]
    let libraries = registeredArtifacts("sysklogdSource").filterIt(
      it.kind == dakLibrary)
    check libraries.mapIt(it.artifactName) == @["libSyslog"]
    for artifact in registeredArtifacts("sysklogdSource"):
      check artifact.packageName == "sysklogdSource"

  test "realizes every command of the canonical interface":
    check executables("sysklogd") == executables("sysklogdSource")
