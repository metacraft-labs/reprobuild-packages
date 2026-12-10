## Interface and graph-shape tests for the scdoc source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

suite "scdocSource source recipe":
  test "pins the 1.11.5 release tarball by its published digest":
    let spec = registeredFetchSpec("scdocSource")
    check spec.url == ScdocSourceUrl
    check spec.url.endsWith("/scdoc_" & ScdocVersion & ".orig.tar.xz")
    check spec.hashHex == ScdocSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("scdocSource")
    check versions.len == 1
    check versions[0].version == ScdocVersion
    check versions[0].sourceRevision == ScdocVersion
    check versions[0].sourceUrl == ScdocSourceUrl
    check versions[0].sourceRepository == ScdocSourceRepository

  test "declares its build tools, and nothing at run time":
    check registeredAuthoredNativeBuildDeps("scdocSource") ==
      @ScdocNativeBuildDeps
    check registeredBuildDeps("scdocSource").len == 0
    # The Makefile writes scdoc.pc with sed and installs with install(1).
    check "sed" in registeredAuthoredNativeBuildDeps("scdocSource")
    check "install-file" in registeredAuthoredNativeBuildDeps("scdocSource")
    check registeredRuntimeDeps("scdocSource").len == 0

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildScdocSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      if action.call.packageName != "make":
        check action.call.packageName notin ["meson", "cmake"]
        continue
      let vars = action.argByName("vars").encodedValues()
      check "PREFIX=/usr" in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes the scdoc executable":
    let artifacts = registeredArtifacts("scdocSource")
    check artifacts.mapIt(it.artifactName) == @["scdoc"]
    check artifacts[0].packageName == "scdocSource"
    check artifacts[0].kind == dakExecutable
