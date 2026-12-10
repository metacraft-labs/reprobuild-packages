## Interface and graph-shape tests for the libx86emu source recipe.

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

suite "libx86emuSource source recipe":
  test "pins the tag archive by the digests Fedora and Debian record":
    let spec = registeredFetchSpec("libx86emuSource")
    check spec.kind == dfkTarball
    check spec.url == Libx86emuSourceUrl
    # The lookaside URL names the file by Fedora's SHA-512.
    check spec.url.startsWith(
      "https://src.fedoraproject.org/repo/pkgs/rpms/libx86emu/")
    check spec.url.endsWith("/sha512/" & Libx86emuSourceSha512 &
      "/libx86emu-3.7.tar.gz")
    check Libx86emuSourceSha512.len == 128
    check spec.hashHex == Libx86emuSourceHash
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("libx86emuSource")
    check versions.len == 1
    check versions[0].version == Libx86emuVersion
    check versions[0].sourceRevision == Libx86emuVersion
    check versions[0].sourceUrl == Libx86emuSourceUrl
    check versions[0].sourceRepository == Libx86emuSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("libx86emuSource") ==
      @Libx86emuNativeBuildDeps
    check registeredBuildDeps("libx86emuSource").len == 0
    check registeredRuntimeDeps("libx86emuSource").len == 0

  test "supplies VERSION and removes git2log before the build":
    resetBuildActionRegistry()
    buildLibx86emuSourcePackage()
    let script = sourcePrepScript()
    check "rm -f ./src/git2log; " in script
    check "printf '%s\\n' 3.7 > ./src/VERSION; " in script
    # The patches run before the tree is copied to the build directory.
    check script.find("./src/VERSION") < script.find("cp -aL ")

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildLibx86emuSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      check "LIBDIR=/usr/lib" in vars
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

  test "publishes the shared library":
    let artifacts = registeredArtifacts("libx86emuSource")
    check artifacts.mapIt(it.artifactName) == @["libX86emu"]
    check artifacts[0].packageName == "libx86emuSource"
    check artifacts[0].kind == dakLibrary
