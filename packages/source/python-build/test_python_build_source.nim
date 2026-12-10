## Interface and build-step tests for the build (PEP 517 frontend) source
## recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/python-build/repro" as buildInterface

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonBuildSource")
  buildPythonBuildSourcePackage()
  registeredShellActions("pythonBuildSource").mapIt(it.command)

suite "pythonBuildSource source recipe":
  test "the canonical interface names the module-root command":
    discard buildInterface.python_build
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "python-build":
        found = true
        check pkg.executables.len == 1
    check found

  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonBuildSource")
    check spec.url == BuildSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/build-" & BuildVersion & ".tar.gz")
    check spec.hashHex == BuildSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonBuildSource")
    check versions.len == 1
    check versions[0].version == BuildVersion
    check versions[0].sourceRevision == BuildVersion
    check versions[0].sourceRepository == BuildSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("pythonBuildSource") ==
      @BuildNativeBuildDeps
    # packaging and pyproject-hooks are build's run-time modules.
    check registeredRuntimeDeps("pythonBuildSource") == @BuildRuntimeDeps
    check "python-packaging" in registeredRuntimeDeps("pythonBuildSource")
    check "python-pyproject-hooks" in registeredRuntimeDeps("pythonBuildSource")

  test "builds itself offline through the PEP 517 hooks":
    let commands = buildCommands()
    let wheel = commands.filterIt(BuildOfflineWheel in it)
    check wheel.len == 1
    check "--no-isolation" in wheel[0]
    check "--skip-dependency-check" in wheel[0]
    check "$out/.build-build/src/src" in wheel[0]
    check "$(python-pyproject-hooks)" in wheel[0]
    check "$(python-packaging)" in wheel[0]
    check "$(python-flit-core)" in wheel[0]
    check "--outdir $out/share/python-wheels" in wheel[0]
    let install = commands.filterIt("from installer import install" in it)
    check install.len == 1
    check "PYTHONPATH=\"$(python-installer)\"" in install[0]
    check install[0].endsWith("$out/share/python-wheels/" & BuildWheel)
    check commands.allIt("pip" notin it and "setup.py" notin it)
    check commands.anyIt("cp -a $extracted/." in it)
    check commands.allIt("cd $extracted" notin it)
    check commands.anyIt(it == "rm -rf $out/.build-build")

  test "smoke-runs the installed frontend":
    let commands = buildCommands()
    check commands.anyIt("python3 -m build --version" in it and
      "$out/share/python-modules" in it)

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonBuildSource")
    check artifacts.mapIt(it.artifactName) == @["python-build"]
    check artifacts[0].kind == dakExecutable
