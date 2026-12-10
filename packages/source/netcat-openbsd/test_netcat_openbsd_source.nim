## Interface and graph-shape tests for the netcat-openbsd source recipe.

import std/[algorithm, os, sequtils, strutils, unittest]

import nimcrypto/sha2
import repro_project_dsl

import ./repro

const PatchesDir = currentSourcePath().parentDir / "patches"

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc buildGraph() =
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildNetcatOpenbsdSourcePackage()

proc sourceScript(): string =
  ## The `sh -c` script that patches `src/` and copies it to the build tree.
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "cp -aL " in argv[2]:
      return argv[2]
  ""

suite "netcatOpenbsdSource source recipe":
  test "pins Debian's orig tarball":
    let spec = registeredFetchSpec("netcatOpenbsdSource")
    check spec.url == NetcatOpenbsdSourceUrl
    check spec.url == "https://snapshot.debian.org/archive/debian/" &
      "20261020T082412Z/pool/main/n/netcat-openbsd/" &
      "netcat-openbsd_1.239.orig.tar.gz"
    check spec.hashHex == NetcatOpenbsdSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("netcatOpenbsdSource")
    check versions.len == 1
    check versions[0].version == NetcatOpenbsdDebianVersion
    check versions[0].sourceRevision == "debian/1.239-1"
    check versions[0].sourceUrl == NetcatOpenbsdSourceUrl
    check versions[0].sourceRepository == NetcatOpenbsdSourceRepository
    check NetcatOpenbsdDebianTarballUrl.endsWith(
      "netcat-openbsd_1.239-1.debian.tar.xz")

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("netcatOpenbsdSource") ==
      @NetcatOpenbsdNativeBuildDeps
    check registeredBuildDeps("netcatOpenbsdSource") ==
      @["libbsd", "libmd"]
    check registeredRuntimeDeps("netcatOpenbsdSource") == @["libbsd"]

  test "carries Debian's patch series unchanged":
    check NetcatOpenbsdPatches.len == 16
    check readFile(PatchesDir / "series") == netcatOpenbsdSeries()
    for (name, digest) in NetcatOpenbsdPatches:
      check toLowerAscii($sha256.digest(readFile(PatchesDir / name))) ==
        digest
    var present: seq[string]
    for kind, path in walkDir(PatchesDir):
      if kind == pcFile:
        present.add(path.extractFilename)
    var expected = NetcatOpenbsdPatches.mapIt(it[0])
    expected.add("series")
    check present.sorted() == expected.sorted()

  test "patches and extends the source before it is copied":
    buildGraph()
    let script = sourceScript()
    check script.len > 0
    for patch in NetcatOpenbsdSourcePatches:
      check patch in script
      check script.find(patch) < script.find("cp -aL ")
    check script.find(NetcatOpenbsdSourcePatches[0]) <
      script.find(NetcatOpenbsdSourcePatches[1])
    check "done < ../patches/series" in NetcatOpenbsdSourcePatches[0]
    check "git apply -p1 " in NetcatOpenbsdSourcePatches[0]
    check "|| exit 1" in NetcatOpenbsdSourcePatches[0]
    check "install: nc" in NetcatOpenbsdSourcePatches[1]
    check "$(DESTDIR)$(PREFIX)/bin/nc" in NetcatOpenbsdSourcePatches[1]
    check ">> src/Makefile" in NetcatOpenbsdSourcePatches[1]

  test "drives Debian's makefile without a configure step":
    buildGraph()
    check NetcatOpenbsdMakeVars[0] ==
      "CFLAGS=-g -O2 -DDEBIAN_VERSION=\\\"1.239-1\\\""
    var builds, installs = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      for value in action.argValues("argv"):
        check "/configure" notin value
      if action.call.packageName != "make":
        continue
      let vars = action.argValues("vars")
      for value in NetcatOpenbsdMakeVars:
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

  test "publishes nc":
    let artifacts = registeredArtifacts("netcatOpenbsdSource")
    check artifacts.mapIt(it.artifactName) == @["nc"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "netcatOpenbsdSource"
