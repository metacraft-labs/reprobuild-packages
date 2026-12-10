## Contract tests for the libtasn1 source recipe, and a check of a present
## build output.

import std/[os, strutils, unittest]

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
  ## The configure action the recipe emits.
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

proc configureCommand(): string =
  ## The shell command of the configure action the recipe emits.
  configureAction().argValues("argv")[2]

suite "libtasn1Source source recipe":
  test "pins the signed upstream release tarball":
    let spec = registeredFetchSpec("libtasn1Source")
    check spec.url == Libtasn1SourceUrl
    check spec.url ==
      "https://ftp.gnu.org/gnu/libtasn1/libtasn1-4.21.0.tar.gz"
    check spec.hashHex == Libtasn1SourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the upstream tag and repository":
    let versions = registeredVersions("libtasn1Source")
    check versions.len == 1
    check versions[0].version == Libtasn1Version
    check versions[0].version == "4.21.0"
    check versions[0].sourceRevision == "v4.21.0"
    check versions[0].sourceUrl == Libtasn1SourceUrl
    check versions[0].sourceRepository == Libtasn1SourceRepository

  test "needs only build-machine tools":
    check registeredAuthoredNativeBuildDeps("libtasn1Source") ==
      @Libtasn1NativeBuildDeps
    check registeredBuildDeps("libtasn1Source").len == 0
    check registeredRuntimeDeps("libtasn1Source").len == 0

  test "configure builds the shared library without the manuals":
    resetBuildActionRegistry()
    buildLibtasn1SourcePackage()
    let command = configureCommand()
    check command.contains("../src/configure --prefix=/usr " &
      Libtasn1ConfigureOptions.join(" ") & " ")
    check "--disable-static" in command
    check "--disable-doc" in command

  test "configure may stamp the source tree":
    # Upstream's configure resets the mtimes of `NEWS.md` and
    # `doc/libtasn1.texi` in the source tree; a read-only source tree makes
    # that a refused source write and fails the build.
    resetBuildActionRegistry()
    buildLibtasn1SourcePackage()
    for root in configureAction().readOnlyRoots:
      checkpoint("read-only root: " & root)
      check not root.endsWith("src")

  test "publishes the one library":
    resetBuildActionRegistry()
    buildLibtasn1SourcePackage()
    let artifacts = registeredArtifacts("libtasn1Source")
    check artifacts.len == 1
    check artifacts[0].packageName == "libtasn1Source"
    check artifacts[0].artifactName == "libTasn1"
    check artifacts[0].kind == dakLibrary

suite "libtasn1 build output":
  test "a present build output is libtasn1 4.21.0":
    let usr = currentSourcePath.parentDir / ".repro" / "output" / "install" /
      "usr"
    if not fileExists(usr / "lib" / "libtasn1.so.6"):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/libtasn1` first")
    else:
      check readFile(usr / "lib" / "pkgconfig" / "libtasn1.pc").contains(
        "\nVersion: " & Libtasn1Version & "\n")
      check readFile(usr / "include" / "libtasn1.h").contains(
        "define ASN1_VERSION \"" & Libtasn1Version & "\"")
      let parser = uncontrolledExecCmdEx("env LD_LIBRARY_PATH=" &
        quoteShell(usr / "lib") & " " & quoteShell(usr / "bin" / "asn1Parser") &
        " --version")
      check parser.exitCode == 0
      check parser.output.splitLines()[0].endsWith(" " & Libtasn1Version)
