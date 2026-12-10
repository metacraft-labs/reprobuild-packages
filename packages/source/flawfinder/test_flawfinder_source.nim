## Interface and build-step tests for the flawfinder source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/flawfinder/repro as flawfinderInterface

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("flawfinderSource")
  buildFlawfinderSourcePackage()
  registeredShellActions("flawfinderSource").mapIt(it.command)

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

suite "flawfinderSource source recipe":
  test "pins the 2.0.20 release archive":
    let spec = registeredFetchSpec("flawfinderSource")
    check spec.url == FlawfinderSourceUrl
    check spec.url == "https://dwheeler.com/flawfinder/flawfinder-2.0.20.tar.gz"
    check spec.hashHex == FlawfinderSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("flawfinderSource")
    check versions.len == 1
    check versions[0].version == FlawfinderVersion
    check versions[0].sourceRevision == FlawfinderVersion
    check versions[0].sourceUrl == FlawfinderSourceUrl
    check versions[0].sourceRepository == FlawfinderSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("flawfinderSource") ==
      @FlawfinderNativeBuildDeps
    check registeredBuildDeps("flawfinderSource").len == 0
    check registeredRuntimeDeps("flawfinderSource") == @FlawfinderRuntimeDeps

  test "builds with the catalog's setuptools and packaging on a copy":
    let commands = buildCommands()
    let build = commands.filterIt("setup.py build" in it)
    check build.len == 1
    check "$(python-setuptools)" in build[0]
    check "$(python-packaging)" in build[0]
    check "PYTHONNOUSERSITE=1" in build[0]
    check "PYTHONDONTWRITEBYTECODE=1" in build[0]
    # setuptools writes its build tree into the working directory.
    check commands.anyIt("cp -a $extracted/. $out/.flawfinder-build/src/" == it)
    check commands.allIt("cd $extracted" notin it)

  test "installs the module as the flawfinder command and drops scratch":
    let commands = buildCommands()
    check commands.anyIt(it ==
      "cp $out/.flawfinder-build/lib/flawfinder.py $out/bin/flawfinder")
    check commands.anyIt("flawfinder.1.gz $out/share/man/man1/" in it)
    check commands.anyIt(it == "rm -rf $out/.flawfinder-build")
    check commands[^1] == "chmod 0755 $out/bin/flawfinder"
    let artifacts = registeredArtifacts("flawfinderSource")
    check artifacts.mapIt(it.artifactName) == @["flawfinder"]
    check artifacts[0].packageName == "flawfinderSource"
    check artifacts[0].kind == dakExecutable

suite "flawfinder interface":
  test "is a name-only identity: upstream publishes no Linux binary":
    let pkg = interfaceNamed("flawfinder")
    check pkg.nixProvisioning.len == 0
    check pkg.tarballProvisioning.len == 0
