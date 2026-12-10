## Interface and graph-shape tests for the memtester source recipe.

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

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

proc sourcePrepScript(): string =
  ## The `sh -c` script of the step that patches and copies the source.
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      let argv = action.argByName("argv").encodedValues()
      check argv.len == 3
      return argv[^1]
  raise newException(ValueError, "the source preparation step is missing")

suite "memtesterSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("memtesterSource")
    check spec.url == MemtesterSourceUrl
    check spec.url == "https://pyropus.ca/software/memtester/" &
      "old-versions/memtester-4.7.1.tar.gz"
    check spec.hashHex == MemtesterSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("memtesterSource")
    check versions.len == 1
    check versions[0].version == MemtesterVersion
    check versions[0].sourceRevision == MemtesterVersion
    check versions[0].sourceUrl == MemtesterSourceUrl
    check versions[0].sourceRepository == MemtesterSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("memtesterSource") ==
      @MemtesterNativeBuildDeps
    check registeredBuildDeps("memtesterSource").len == 0
    check registeredRuntimeDeps("memtesterSource").len == 0

  test "swaps in the declared compiler and the share/man path":
    resetBuildActionRegistry()
    buildMemtesterSourcePackage()
    let script = sourcePrepScript()
    check script.startsWith("set -e; ")
    for patch in MemtesterSourcePatches:
      check (patch & "; ") in script
    check "sed -i '1s/^cc /gcc /' ./src/conf-cc ./src/conf-ld; " in script
    # The patches run before the tree is copied to the build directory.
    check script.find("conf-cc") < script.find("cp -aL ")

  test "installs under DESTDIR through INSTALLPATH":
    resetBuildActionRegistry()
    buildMemtesterSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      check "INSTALLPATH=$(DESTDIR)/usr" in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the program":
    let artifacts = registeredArtifacts("memtesterSource")
    check artifacts.mapIt(it.artifactName) == @["memtester"]
    check artifacts[0].packageName == "memtesterSource"
    check artifacts[0].kind == dakExecutable
