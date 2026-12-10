## Interface and graph-shape tests for the traceroute source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc buildGraph() =
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildTracerouteSourcePackage()

suite "tracerouteSource source recipe":
  test "pins the SourceForge release tarball":
    let spec = registeredFetchSpec("tracerouteSource")
    check spec.url == TracerouteSourceUrl
    check spec.url == "https://downloads.sourceforge.net/project/" &
      "traceroute/traceroute/traceroute-2.1.6/traceroute-2.1.6.tar.gz"
    check spec.hashHex == TracerouteSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("tracerouteSource")
    check versions.len == 1
    check versions[0].version == TracerouteVersion
    check versions[0].sourceRevision == TracerouteVersion
    check versions[0].sourceUrl == TracerouteSourceUrl
    check versions[0].sourceRepository == TracerouteSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("tracerouteSource") ==
      @TracerouteNativeBuildDeps
    check registeredBuildDeps("tracerouteSource") == newSeq[string]()
    check registeredRuntimeDeps("tracerouteSource") == newSeq[string]()

  test "drives the upstream makefiles without a configure step":
    buildGraph()
    var builds, installs = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName != "make":
        continue
      let vars = action.argValues("vars")
      for value in TracerouteMakeVars:
        check value in vars
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        # `out` under the build tree: relative here, absolute in a build.
        check vars.anyIt(it == "DESTDIR=out" or
          (it.startsWith("DESTDIR=/") and it.endsWith("/build/out")))
    check builds == 1
    check installs == 1

  test "patches the -lm prerequisite before the source is copied":
    buildGraph()
    var found = false
    for action in registeredBuildActions():
      let argv = action.argValues("argv")
      if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
          "cp -aL " in argv[2]:
        found = true
        for patch in TracerouteSourcePatches:
          check patch in argv[2]
          check argv[2].find(patch) < argv[2].find("cp -aL ")
    check found
    check "-L% -lm,$(LIBS)" in TracerouteSourcePatches[0]
    check "exit 1" in TracerouteSourcePatches[1]

  test "publishes traceroute":
    let artifacts = registeredArtifacts("tracerouteSource")
    check artifacts.mapIt(it.artifactName) == @["traceroute"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "tracerouteSource"
