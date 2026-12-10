## Contract tests for the GNU units source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "unitsSource source recipe":
  test "pins the upstream 2.27 release tarball":
    let spec = registeredFetchSpec("unitsSource")
    check spec.kind == dfkTarball
    check spec.url == UnitsSourceUrl
    check spec.url == "https://ftp.gnu.org/gnu/units/units-2.27.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == UnitsSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("unitsSource")
    check versions.len == 1
    check versions[0].version == UnitsVersion

  test "links readline and needs no parser or documentation generator":
    check registeredAuthoredNativeBuildDeps("unitsSource") ==
      @UnitsNativeBuildDeps
    check registeredBuildDeps("unitsSource") == @UnitsBuildDeps
    check registeredRuntimeDeps("unitsSource") == @UnitsBuildDeps
    let deps = registeredNativeBuildDeps("unitsSource")
    for absent in ["bison", "texinfo", "python3"]:
      check not deps.anyIt(it.startsWith(absent))

  test "installs a relocatable tree without the Python updater":
    check "--enable-relocation" in UnitsConfigureOptions
    check "--sharedstatedir=/usr/share" in UnitsConfigureOptions
    check "ac_cv_path_PYTHON=no" in UnitsConfigureOptions

  test "passes the configure options":
    resetBuildActionRegistry()
    buildUnitsSourcePackage()
    var configures = 0
    for action in registeredBuildActions():
      let argv = action.call.arguments.mapIt(it.encodedValue).join(" ")
      if argv.contains("/configure --prefix=/usr"):
        inc configures
        for option in UnitsConfigureOptions:
          check argv.contains(option)
    check configures == 1

  test "publishes the units command":
    let artifacts = registeredArtifacts("unitsSource")
    check artifacts.mapIt(it.artifactName) == @["units"]
    check artifacts[0].kind == dakExecutable
