## Contract tests for the colordiff source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name:
      if arg.encodedValue.len > 0:
        return arg.encodedValue.split('\x1f')
      return @[]

suite "colordiffSource source recipe":
  test "pins the upstream 1.0.22 release tarball":
    let spec = registeredFetchSpec("colordiffSource")
    check spec.kind == dfkTarball
    check spec.url == ColordiffSourceUrl
    check spec.url == "https://www.colordiff.org/colordiff-1.0.22.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ColordiffSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("colordiffSource")
    check versions.len == 1
    check versions[0].version == ColordiffVersion
    check versions[0].sourceRevision == "v1.0.22"

  test "declares its build tools and its Perl and diff runtime":
    check registeredAuthoredNativeBuildDeps("colordiffSource") ==
      @ColordiffNativeBuildDeps
    check registeredRuntimeDeps("colordiffSource") == @ColordiffRuntimeDeps

  test "uses the shipped manual pages instead of regenerating them":
    # The release tarball carries colordiff.1 and cdiff.1; a documentation
    # tool here would mean the recipe had moved to the git tree.
    let deps = registeredNativeBuildDeps("colordiffSource")
    for absent in ["xmlto", "docbook", "w3m", "lynx"]:
      check not deps.anyIt(it.startsWith(absent))
    check ColordiffSourcePatches.anyIt(it.contains(".DEFAULT_GOAL"))
    check ColordiffSourcePatches.anyIt(it.contains("/^TMPDIR=/d"))

  test "installs into the standard prefix with no configure step":
    resetBuildActionRegistry()
    buildColordiffSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      if action.call.packageName != "make":
        continue
      let vars = action.argValues("vars")
      for value in ColordiffMakeVars:
        check value in vars
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes the colordiff command":
    let artifacts = registeredArtifacts("colordiffSource")
    check artifacts.mapIt(it.artifactName) == @["colordiff"]
    check artifacts[0].kind == dakExecutable
