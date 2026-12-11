## Contract tests for the calc source recipe.
##
## They check the release pin, the libraries it builds against, the `make`
## variables (including the `readline` configurable) and the artifacts the
## recipe publishes. They do not replace a real from-source build.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc actionById(id: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.id == id:
      return action
  raise newException(ValueError, "action not found: " & id)

const
  BuildId = "autotools-make-build-calcSource-build"
  InstallId = "autotools-make-install-calcSource-build"

suite "calcSource source recipe":
  test "pins the upstream 2.17.0.2 release archive and its digest":
    let versions = registeredVersions("calcSource")
    check versions.len == 1
    check versions[0].version == CalcVersion
    check versions[0].sourceRevision == "v2.17.0.2"
    check versions[0].sourceUrl == CalcSourceUrl
    check versions[0].sourceRepository == CalcSourceRepository

    let fetch = registeredFetchSpec("calcSource")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://www.isthe.com/chongo/src/calc/calc-2.17.0.2.tar.bz2"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "43f89374971726e1d7d7b711a3f693d2dc6850553e543372173618705e57e7f4"
    check fetch.extractStrip == 1

  test "builds and runs against the catalog's readline and ncurses":
    check registeredBuildDeps("calcSource") == @CalcLibraryDeps
    check registeredRuntimeDeps("calcSource") == @CalcLibraryDeps
    let nativeDeps = registeredAuthoredNativeBuildDeps("calcSource")
    for tool in ["gcc >=11", "make >=4", "bash", "bzip2", "gzip"]:
      check tool in nativeDeps
    for tool in ["man", "groff", "autoconf", "automake"]:
      check not nativeDeps.anyIt(it.startsWith(tool))

  test "the readline configurable is declared and on by default":
    check CalcReadlineConfigKey in registeredConfigKeys()
    check calcReadlineRequested()

  test "makes upstream's Makefile with readline and the /usr layout":
    resetBuildActionRegistry()
    buildCalcSourcePackage()
    let build = actionById(BuildId)
    check build.argValues("targets").len == 0
    let buildVars = build.argValues("vars")
    for value in calcMakeVars(true):
      check value in buildVars
    check "EXTRA_CFLAGS=-Wno-error=format-security" in buildVars
    check "READLINE_EXTRAS=-lhistory -ltinfow" in buildVars
    check not buildVars.anyIt("-lncurses" in it)
    check not buildVars.anyIt(it.startsWith("T="))
    check not buildVars.anyIt(it.startsWith("LDCONFIG="))
    for dep in ["readline", "ncurses"]:
      check dep in build.toolIdentityRefs

  test "sets the install root only when installing":
    resetBuildActionRegistry()
    buildCalcSourcePackage()
    let installVars = actionById(InstallId).argValues("vars")
    for value in CalcInstallMakeVars:
      check value in installVars
    for value in calcMakeVars(true):
      check value in installVars
    check installVars.anyIt(it.startsWith("DESTDIR="))

  test "turning readline off blanks the readline variables":
    setConfigurable[bool](CalcReadlineConfigKey, false)
    try:
      resetBuildActionRegistry()
      buildCalcSourcePackage()
      let buildVars = actionById(BuildId).argValues("vars")
      for value in CalcNoReadlineMakeVars:
        check value in buildVars
      for value in CalcReadlineMakeVars:
        check value notin buildVars
    finally:
      resetConfigurable(CalcReadlineConfigKey)
    check calcReadlineRequested()

  test "publishes calc and libcalc":
    let artifacts = registeredArtifacts("calcSource")
    check artifacts.len == 2
    check artifacts.anyIt(it.artifactName == "calc" and
      it.kind == dakExecutable)
    check artifacts.anyIt(it.artifactName == "libCalc" and
      it.kind == dakLibrary)
    check artifacts.allIt(it.packageName == "calcSource")
