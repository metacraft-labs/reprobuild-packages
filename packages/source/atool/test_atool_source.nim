## Contract tests for the atool source recipe.
##
## They check the release pin, the configure fix, the `#!` rewrite and the
## commands the recipe publishes. They do not replace a real from-source
## build.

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

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

suite "atoolSource source recipe":
  test "pins the upstream 0.39.0 release archive":
    let versions = registeredVersions("atoolSource")
    check versions.len == 1
    check versions[0].version == AtoolVersion
    check versions[0].sourceRevision == "0.39.0"
    check versions[0].sourceUrl == AtoolSourceUrl
    check versions[0].sourceRepository == AtoolSourceRepository

    let fetch = registeredFetchSpec("atoolSource")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://download.savannah.nongnu.org/releases/atool/atool-0.39.0.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "aaf60095884abb872e25f8e919a8a63d0dabaeca46faeba87d12812d6efc703b"
    check fetch.extractStrip == 1

  test "needs perl to build and to run, and no compiler":
    let nativeDeps = registeredAuthoredNativeBuildDeps("atoolSource")
    for tool in ["perl", "make >=4", "gzip", "sed", "ln"]:
      check tool in nativeDeps
    for tool in ["gcc", "bash", "autoconf", "automake"]:
      check not nativeDeps.anyIt(it.startsWith(tool))
    check registeredBuildDeps("atoolSource").len == 0
    check registeredRuntimeDeps("atoolSource") == @[AtoolPerl]

  test "removes the configure bashism before configure runs":
    resetBuildActionRegistry()
    buildAtoolSourcePackage()
    let script = configureAction().argValues("argv")[2]
    check AtoolConfigureBashismFix in script
    check script.find(AtoolConfigureBashismFix) <
      script.find("../src/configure ")
    check "if test \"$(printf %.1s \"$startperl\")\" = \"#\" ; then/" in
      AtoolConfigureBashismFix
    check "autoreconf" notin script
    check script.endsWith(
      "../src/configure --prefix=/usr --sysconfdir=/etc" &
      " && : > .repro-configure.stamp")

  test "points the installed script at the perl on PATH":
    resetBuildActionRegistry()
    buildAtoolSourcePackage()
    let cleanup = actionById("autotools-la-cleanup-atoolSource-build")
    check ("( " & AtoolShebangRewrite & " ); ") in
      cleanup.argValues("argv")[2]
    check "#!/usr/bin/env perl|" in AtoolShebangRewrite
    check "perl" in cleanup.toolIdentityRefs
    check "sed" in cleanup.toolIdentityRefs

  test "publishes atool and its six front ends":
    let artifacts = registeredArtifacts("atoolSource")
    check artifacts.mapIt(it.artifactName) == @AtoolCommands
    for artifact in artifacts:
      check artifact.packageName == "atoolSource"
      check artifact.kind == dakExecutable
