## Interface and graph-shape tests for the antimicrox source recipe.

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

proc findCmakeConfigureAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.executableName == "cmakeBin" and
        action.call.subcommand == "configure":
      return action
  raise newException(ValueError, "cmake configure action not found")

suite "antimicroxSource source recipe":
  test "pins the 3.6.2 tag archive by its SHA-512 and SHA-256":
    let spec = registeredFetchSpec("antimicroxSource")
    check spec.url == AntimicroxSourceUrl
    check spec.url ==
      "https://src.fedoraproject.org/repo/pkgs/rpms/antimicrox/" &
        "antimicrox-3.6.2.tar.gz/sha512/" & AntimicroxSourceSha512 &
        "/antimicrox-3.6.2.tar.gz"
    check AntimicroxSourceSha512.len == 128
    check spec.hashHex == AntimicroxSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("antimicroxSource")
    check versions.len == 1
    check versions[0].version == AntimicroxVersion
    check versions[0].sourceRevision == "3.6.2"
    check versions[0].sourceUrl == AntimicroxSourceUrl
    check versions[0].sourceRepository == AntimicroxSourceRepository
    check AntimicroxCommit.len == 40

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("antimicroxSource") ==
      @AntimicroxNativeBuildDeps
    let buildDeps = registeredBuildDeps("antimicroxSource")
    # The recipe's own build dependencies come first. The DSL adds the two
    # libraries Qt 6 Gui's CMake package needs after them, for every Qt 6
    # consumer that does not name them itself.
    check buildDeps.len == AntimicroxBuildDeps.len + 2
    check buildDeps[0 ..< AntimicroxBuildDeps.len] == @AntimicroxBuildDeps
    check buildDeps[AntimicroxBuildDeps.len .. ^1] ==
      @["libxkbcommon >=1.5", "mesa >=23.3"]
    check registeredRuntimeDeps("antimicroxSource") == @AntimicroxRuntimeDeps
    # No X11 libraries: events go through uinput.
    for dep in buildDeps:
      check dep.split(' ')[0] notin ["libx11", "libxi", "libxtst"]

  test "configures Qt 6, uinput without X11, no update check, a fixed version":
    resetBuildActionRegistry()
    buildAntimicroxSourcePackage()
    let configure = findCmakeConfigureAction()
    let cacheVars = configure.argByName("cacheVars").encodedValues()
    for value in AntimicroxCacheVars:
      check value in cacheVars
    check "USE_QT6_BY_DEFAULT=ON" in cacheVars
    check "CHECK_FOR_UPDATES=OFF" in cacheVars
    check "ANTIMICROX_PKG_VERSION=3.6.2" in cacheVars
    check "WITH_UINPUT=ON" in cacheVars
    check "WITH_X11=OFF" in cacheVars
    check "INSTALL_UINPUT_UDEV_RULES=ON" in cacheVars
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "autotools"]

  test "installs the uinput udev rule under the staged prefix":
    # cmake_package installs with `cmake --install --prefix <stage>/usr`, not
    # DESTDIR, so upstream's absolute destination would leave the stage.
    check AntimicroxUdevDirPatch.startsWith("sed -i ")
    check "DESTINATION \"/usr/lib/udev/rules.d/\"" in AntimicroxUdevDirPatch
    check "|DESTINATION \"lib/udev/rules.d\"|" in AntimicroxUdevDirPatch
    check AntimicroxUdevDirPatch.endsWith(" src/CMakeLists.txt")

  test "publishes the program":
    let artifacts = registeredArtifacts("antimicroxSource")
    check artifacts.mapIt(it.artifactName) == @["antimicrox"]
    check artifacts[0].packageName == "antimicroxSource"
    check artifacts[0].kind == dakExecutable
