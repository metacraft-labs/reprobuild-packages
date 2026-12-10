## Interface and build-step tests for the psutil source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonPsutilSource")
  buildPythonPsutilSourcePackage()
  registeredShellActions("pythonPsutilSource").mapIt(it.command)

suite "pythonPsutilSource source recipe":
  test "pins the PyPI sdist by PyPI's published digest":
    let spec = registeredFetchSpec("pythonPsutilSource")
    check spec.url == PsutilSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/psutil-7.2.2.tar.gz")
    check spec.hashHex ==
      "0746f5f8d406af344fd547f1c8daa5f5c33dbc293bb8d6a16d80b4bb88f59372"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonPsutilSource")
    check versions.len == 1
    check versions[0].version == PsutilVersion
    check versions[0].sourceRevision == "release-7.2.2"
    check versions[0].sourceRepository == PsutilSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("pythonPsutilSource") ==
      @PsutilNativeBuildDeps
    check registeredBuildDeps("pythonPsutilSource") == @PsutilBuildDeps
    check registeredRuntimeDeps("pythonPsutilSource") == @PsutilRuntimeDeps
    for dep in ["python3 >=3.6", "python-setuptools", "python-packaging",
                "gcc >=11"]:
      check dep in registeredAuthoredNativeBuildDeps("pythonPsutilSource")
    check "linux-headers >=4.19" in registeredBuildDeps("pythonPsutilSource")

  test "builds with the catalog's setuptools and packaging on a copy":
    let commands = buildCommands()
    let compile = commands.filterIt("setup.py build " in it)
    check compile.len == 1
    check "PYTHONPATH=\"$(python-packaging):$(python-setuptools)\"" in
      compile[0]
    check "CC=gcc " in compile[0]
    check "PYTHONNOUSERSITE=1" in compile[0]
    check "--build-lib $out/.psutil-build/lib" in compile[0]
    check compile[0].startsWith("cd $out/.psutil-build/src && ")
    # setup.py writes beside its sources, so it never runs in $extracted.
    check commands.anyIt("cp -a $extracted/. $out/.psutil-build/src/" == it)
    check commands.allIt("cd $extracted" notin it)

  test "keeps only the built package, extension included":
    let commands = buildCommands()
    check commands.anyIt(
      "cp -a $out/.psutil-build/lib/psutil $out/share/python-modules/" == it)
    check commands.anyIt("rm -rf $out/.psutil-build" == it)
    check commands.anyIt(
      "/psutil/_psutil_linux.abi3.so" in it and "expected psutil" in it)
    # The scratch tree is removed after the copy, not before.
    let copyAt = commands.find(
      "cp -a $out/.psutil-build/lib/psutil $out/share/python-modules/")
    let removeAt = commands.find("rm -rf $out/.psutil-build")
    check copyAt >= 0
    check removeAt > copyAt

  test "publishes the module root through python-psutil":
    let commands = buildCommands()
    check commands.anyIt("> $out/bin/python-psutil" in it and
      "share/python-modules" in it)
    let artifacts = registeredArtifacts("pythonPsutilSource")
    check artifacts.mapIt(it.artifactName) == @["python-psutil"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "pythonPsutilSource"
