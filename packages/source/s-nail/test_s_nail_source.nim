## Interface and graph-shape tests for the S-nail source recipe, and a
## check that a present build output reports its version and features.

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
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "cp -aL " in argv[2]:
      return argv[2]
  raise newException(ValueError, "prepare action not found")

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "sNailSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("sNailSource")
    check spec.url == SNailSourceUrl
    check spec.url == "https://ftp.sdaoden.eu/s-nail-14.9.25.tar.xz"
    check spec.hashHex == SNailSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sNailSource")
    check versions.len == 1
    check versions[0].version == SNailVersion
    check versions[0].sourceRevision == "v14.9.25"
    check versions[0].sourceUrl == SNailSourceUrl
    check versions[0].sourceRepository == SNailSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("sNailSource") ==
      @SNailNativeBuildDeps
    check registeredBuildDeps("sNailSource") == @SNailBuildDeps
    check registeredRuntimeDeps("sNailSource") == @SNailRuntimeDeps

  test "the prepare step edits the copied scripts, then copies the tree":
    resetBuildActionRegistry()
    buildSNailSourcePackage()
    let script = prepareScript()
    check script.startsWith("set -e; " & SNailSourcePatches.join("; ") &
      "; ")
    check "cp -aL src/. build/" in script
    check "../src/configure" notin script

  test "the edits make `make` configure and find libtinfow":
    check SNailSourcePatches[0] ==
      "sed -i 's/^ohno: build$/ohno: config .WAIT build/' ./src/makefile"
    check "__terminfolib -ltinfow -ltinfow || " &
      "__terminfolib -ltinfo -ltinfo ||" in SNailSourcePatches[1]
    check SNailSourcePatches[1].startsWith(
      "grep -q -- '__terminfolib -ltinfow' ./src/mk/make-config.sh || ")
    check "CFLAGS=\"-O2 $(CFLAGS)\" LDFLAGS=" in SNailSourcePatches[2]

  test "build and install pass every setting to make":
    resetBuildActionRegistry()
    buildSNailSourcePackage()
    let makes = makeActions()
    check makes.len == 2
    for action in makes:
      let vars = action.argValues("vars")
      for setting in SNailMakeSettings:
        check setting in vars
    check makes.anyIt(it.argValues("vars").anyIt(it.startsWith("DESTDIR=")))
    for setting in ["OPT_AUTOCC=no", "OPT_TLS=require",
                    "OPT_TERMCAP_VIA_TERMINFO=require", "OPT_DOTLOCK=no",
                    "VAL_PREFIX=/usr", "VAL_SYSCONFDIR=/etc"]:
      check setting in SNailMakeSettings

  test "publishes s-nail":
    resetBuildActionRegistry()
    buildSNailSourcePackage()
    let artifacts = registeredArtifacts("sNailSource")
    check artifacts.mapIt(it.artifactName) == @["s-nail"]
    for artifact in artifacts:
      check artifact.packageName == "sNailSource"
      check artifact.kind == dakExecutable

suite "s-nail build output":
  test "a present build output reports its version, TLS and terminfo":
    let usr = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr"
    if not fileExists(usr / "bin" / "s-nail"):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/s-nail` first")
    else:
      let bin = quoteShell(usr / "bin" / "s-nail")
      let version = uncontrolledExecCmdEx(bin & " -V")
      check version.exitCode == 0
      check version.output.startsWith("s-nail v" & SNailVersion & ", " &
        SNailReleaseDate)
      let features = uncontrolledExecCmdEx(bin & " -:/ -Xversion -Xx")
      check features.exitCode == 0
      for feature in ["+tls", "+termcap", "+mle", "+iconv", "-dotlock"]:
        check feature in features.output
      check fileExists(usr / "share" / "man" / "man1" / "s-nail.1")
      check fileExists(usr.parentDir / "etc" / "s-nail.rc")
