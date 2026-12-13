## Contract tests for the JOE source recipe and its canonical interface.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/joe/repro as joeInterface

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

suite "joeSource source recipe":
  test "pins the SourceForge release tarball":
    let spec = registeredFetchSpec("joeSource")
    check spec.url == JoeSourceUrl
    check spec.url == "https://downloads.sourceforge.net/project/" &
      "joe-editor/JOE%20sources/joe-4.8/joe-4.8.tar.gz"
    check spec.hashHex == JoeSourceHash
    check spec.hashHex ==
      "6995b28ee20dcdbbcb5a45a4c110642dc96d67748aea27450c74cdb4dd07cc20"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("joeSource")
    check versions.len == 1
    check versions[0].version == JoeVersion
    check versions[0].sourceRevision == "releases/joe-4.8"
    check versions[0].sourceUrl == JoeSourceUrl
    check versions[0].sourceRepository == JoeSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("joeSource") == @JoeNativeBuildDeps
    check registeredBuildDeps("joeSource") == @JoeBuildDeps
    check registeredRuntimeDeps("joeSource") == @JoeBuildDeps

  test "configures, builds and installs through autotools":
    resetBuildActionRegistry()
    buildJoeSourcePackage()
    let actions = registeredBuildActions()
    check actions.anyIt(it.call.packageName == "make")
    for action in actions:
      check action.call.packageName notin ["meson", "cmake", "cargo"]

  test "configures and builds inside the source tree, linking libtinfow":
    resetBuildActionRegistry()
    buildJoeSourcePackage()
    var configure: BuildActionDef
    var makes = 0
    for action in registeredBuildActions():
      if action.commandStatsId == "autotools_package.configure":
        configure = action
      elif action.call.packageName == "make":
        check action.cwdCustomPath == "src"
        if action.argByName("targets").encodedValue.len == 0:
          # The compile writes into the source tree it was configured in.
          check action.declaredOutputs == @["src"]
        inc makes
    check makes == 2
    let script = configure.argByName("argv").encodedValue.split('\x1f')[2]
    check "mkdir -p src && cd src && " in script
    check "../src/configure --prefix=/usr LIBS=-ltinfow" in script
    # An in-tree build keeps the extracted source; nothing is wiped.
    check "rm -rf" notin script
    check configure.declaredOutputs == @["src"]
    check configure.outputs == @["src/Makefile"]

  test "stages the desktop database update under DESTDIR":
    resetBuildActionRegistry()
    buildJoeSourcePackage()
    var script = ""
    for action in registeredBuildActions():
      if action.commandStatsId == "autotools_package.configure":
        script = action.argByName("argv").encodedValue.split('\x1f')[2]
    let pair = JoeDesktopDestdirPatch & "; " & JoeDesktopDestdirCheck & ";"
    let at = script.find(pair)
    check at >= 0
    check at < script.find("mkdir -p src && cd src && ")
    check script.startsWith("set -e; ")
    check "update-desktop-database $(DESTDIR)$(desktopdir)" in
      JoeDesktopDestdirPatch

  test "publishes the editor":
    let artifacts = registeredArtifacts("joeSource")
    check artifacts.mapIt(it.artifactName) == @["joe"]
    check artifacts[0].packageName == "joeSource"
    check artifacts[0].kind == dakExecutable

suite "joe interface":
  test "is declared once, with no prebuilt realization":
    let hits = registeredPackages().filterIt(it.packageName == "joe")
    check hits.len == 1
    check hits[0].tarballProvisioning.len == 0
