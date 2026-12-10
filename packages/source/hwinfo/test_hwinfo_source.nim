## Interface and graph-shape tests for the hwinfo source recipe.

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

suite "hwinfoSource source recipe":
  test "pins the tag archive by the digest Fedora records":
    let spec = registeredFetchSpec("hwinfoSource")
    check spec.kind == dfkTarball
    check spec.url == HwinfoSourceUrl
    # The lookaside URL names the file by Fedora's SHA-512.
    check spec.url.startsWith(
      "https://src.fedoraproject.org/repo/pkgs/rpms/hwinfo/")
    check spec.url.endsWith("/sha512/" & HwinfoSourceSha512 &
      "/hwinfo-26.0.tar.gz")
    check HwinfoSourceSha512.len == 128
    check spec.hashHex == HwinfoSourceHash
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("hwinfoSource")
    check versions.len == 1
    check versions[0].version == HwinfoVersion
    check versions[0].sourceRevision == HwinfoVersion
    check versions[0].sourceUrl == HwinfoSourceUrl
    check versions[0].sourceRepository == HwinfoSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("hwinfoSource") ==
      @HwinfoNativeBuildDeps
    # Both libraries are catalog identities with source recipes here.
    check registeredBuildDeps("hwinfoSource") == @["libx86emu", "util-linux"]
    check registeredRuntimeDeps("hwinfoSource") == @HwinfoBuildDeps

  test "supplies VERSION, removes git2log, runs flex and builds serially":
    resetBuildActionRegistry()
    buildHwinfoSourcePackage()
    let script = sourcePrepScript()
    check script.startsWith("set -e; ")
    for patch in HwinfoSourcePatches:
      check (patch & "; ") in script
    check "printf '%s\\n' 26.0 > ./src/VERSION; " in script
    check "\\tflex isdn_cdb.lex/' ./src/src/isdn/cdb/Makefile" in script
    check "printf '\\n.NOTPARALLEL:\\n' >> ./src/Makefile.common; " in script
    # The patches run before the tree is copied to the build directory.
    check script.find("isdn_cdb") < script.find("cp -aL ")

  test "drives the upstream Makefile serially without a configure step":
    resetBuildActionRegistry()
    buildHwinfoSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in HwinfoMakeVars:
        check value in vars
      check ("MAKEFLAGS", "-j1") in action.env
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

  test "publishes the program and the library":
    let artifacts = registeredArtifacts("hwinfoSource")
    check artifacts.mapIt(it.artifactName) == @["hwinfo", "libHd"]
    check artifacts.allIt(it.packageName == "hwinfoSource")
    check artifacts[0].kind == dakExecutable
    check artifacts[1].kind == dakLibrary
