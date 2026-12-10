## Interface and build-step tests for the gbinder-python source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonGbinderSource")
  buildPythonGbinderSourcePackage()
  registeredShellActions("pythonGbinderSource").mapIt(it.command)

suite "pythonGbinderSource source recipe":
  test "pins the upstream 1.3 tag archive":
    let spec = registeredFetchSpec("pythonGbinderSource")
    check spec.url == GbinderPythonSourceUrl
    check spec.url ==
      "https://github.com/waydroid/gbinder-python/archive/refs/tags/1.3.0.tar.gz"
    check spec.hashHex == GbinderPythonSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonGbinderSource")
    check versions.len == 1
    check versions[0].version == GbinderPythonVersion
    check versions[0].version.startsWith("1.3.")
    check versions[0].sourceRevision == GbinderPythonVersion
    check versions[0].sourceRepository == GbinderPythonSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("pythonGbinderSource") ==
      @GbinderPythonNativeBuildDeps
    check registeredBuildDeps("pythonGbinderSource") == @GbinderPythonBuildDeps
    check registeredRuntimeDeps("pythonGbinderSource") ==
      @GbinderPythonBuildDeps
    check "libgbinder >=1.1.56" in registeredBuildDeps("pythonGbinderSource")

  test "cythonizes and compiles with the catalog's setuptools and Cython":
    let commands = buildCommands()
    let compile = commands.filterIt("setup.py build_ext" in it)
    check compile.len == 1
    check "$(python-setuptools)" in compile[0]
    check "$(python-cython)" in compile[0]
    check "--build-lib $out/" & GbinderPythonModuleRoot in compile[0]
    # Cython writes beside the .pyx, so the build runs on a copy.
    check commands.anyIt("cp -a $extracted/." in it)
    check commands.allIt("cd $extracted" notin it)

  test "keeps only the extension module and publishes its root":
    let commands = buildCommands()
    check commands.anyIt("rm -rf $out/.gbinder-build" == it)
    check commands.anyIt("gbinder*.so" in it and
      "expected one gbinder extension module" in it)
    let artifacts = registeredArtifacts("pythonGbinderSource")
    check artifacts.mapIt(it.artifactName) == @["python-gbinder"]
    check artifacts[0].kind == dakExecutable
