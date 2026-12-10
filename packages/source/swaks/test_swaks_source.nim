## Interface and graph-shape tests for the swaks source recipe, and a check
## that a present build output runs.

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

proc prepareScript(): string =
  ## The `sh -c` script of the step that prepares the build tree.
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "cp -aL " in argv[2]:
      return argv[2]
  raise newException(ValueError, "build-tree preparation action not found")

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "swaksSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("swaksSource")
    check spec.url == SwaksSourceUrl
    check spec.url ==
      "https://www.jetmore.org/john/code/swaks/files/swaks-20240103.0.tar.gz"
    check spec.hashHex == SwaksSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("swaksSource")
    check versions.len == 1
    check versions[0].version == SwaksVersion
    check versions[0].sourceRevision == "v20240103.0"
    check versions[0].sourceUrl == SwaksSourceUrl
    check versions[0].sourceRepository == SwaksSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("swaksSource") ==
      @SwaksNativeBuildDeps
    check registeredBuildDeps("swaksSource").len == 0
    check registeredRuntimeDeps("swaksSource") == @SwaksRuntimeDeps
    # Nothing is compiled.
    for compiler in ["gcc", "clang", "autoconf", "automake"]:
      check not registeredNativeBuildDeps("swaksSource").anyIt(
        it.startsWith(compiler))

  test "writes its Makefile before the tree is copied, with no configure":
    resetBuildActionRegistry()
    buildSwaksSourcePackage()
    let script = prepareScript()
    check script.startsWith("set -e; " & swaksSourcePatches()[0] & "; ")
    check "cp -aL src/. build/" in script
    # No configure script runs; the engine's own stamp file is not one.
    check "/configure" notin script

  test "the written Makefile renders the page and installs both files":
    let makefile = swaksMakefile()
    check '\'' notin makefile
    for line in makefile.splitLines():
      if line.len > 0 and not line.contains(':'):
        check line.startsWith("\t")
    check "\tpod2man --section=1 --name=SWAKS --release=\"swaks " &
      "20240103.0\" --date=2024-01-03 swaks swaks.1\n" in makefile
    check "\tcp swaks $(DESTDIR)/usr/bin/swaks\n" in makefile
    check "\tchmod 0755 $(DESTDIR)/usr/bin/swaks\n" in makefile
    check "\tcp swaks.1 $(DESTDIR)/usr/share/man/man1/swaks.1\n" in makefile

  test "runs make once to build and once to install":
    resetBuildActionRegistry()
    buildSwaksSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check action.argValues("vars").anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes swaks":
    resetBuildActionRegistry()
    buildSwaksSourcePackage()
    let artifacts = registeredArtifacts("swaksSource")
    check artifacts.mapIt(it.artifactName) == @["swaks"]
    check artifacts[0].packageName == "swaksSource"
    check artifacts[0].kind == dakExecutable

suite "swaks build output":
  test "a present build output reports its version":
    let root = currentSourcePath.parentDir / ".repro" / "output" / "install" /
      "usr"
    if not fileExists(root / "bin" / "swaks"):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/swaks` first")
    else:
      let swaks = uncontrolledExecCmdEx(quoteShell(root / "bin" / "swaks") &
        " --version")
      check swaks.exitCode == 0
      check swaks.output.startsWith("swaks version " & SwaksVersion & "\n")
      check fileExists(root / "share" / "man" / "man1" / "swaks.1")
