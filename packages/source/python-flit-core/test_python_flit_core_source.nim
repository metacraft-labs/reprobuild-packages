## Interface and build-step tests for the flit_core source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/python-flit-core/repro" as flitCoreInterface

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonFlitCoreSource")
  buildPythonFlitCoreSourcePackage()
  registeredShellActions("pythonFlitCoreSource").mapIt(it.command)

suite "pythonFlitCoreSource source recipe":
  test "the canonical interface names the module-root command":
    discard flitCoreInterface.python_flit_core
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "python-flit-core":
        found = true
        check pkg.executables.len == 1
        check pkg.libraries.len == 0
    check found

  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonFlitCoreSource")
    check spec.url == FlitCoreSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/flit_core-" & FlitCoreVersion & ".tar.gz")
    check spec.hashHex == FlitCoreSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonFlitCoreSource")
    check versions.len == 1
    check versions[0].version == FlitCoreVersion
    check versions[0].sourceRevision == FlitCoreVersion
    check versions[0].sourceRepository == FlitCoreSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("pythonFlitCoreSource") ==
      @FlitCoreNativeBuildDeps
    check registeredRuntimeDeps("pythonFlitCoreSource") == @FlitCoreRuntimeDeps

  test "builds its own wheel and installs it without pip":
    let commands = buildCommands()
    let wheel = commands.filterIt("-m flit_core.wheel" in it)
    check wheel.len == 1
    check "--outdir $out/share/python-wheels" in wheel[0]
    check "SOURCE_DATE_EPOCH=" in wheel[0]
    # No other build backend or installer is on the path for this step.
    check "PYTHONPATH" notin wheel[0]
    let install = commands.filterIt("bootstrap_install.py" in it)
    check install.len == 1
    check FlitCoreWheel in install[0]
    check "--installdir $out/share/python-modules" in install[0]
    check commands.allIt("pip" notin it and "setup.py" notin it)
    # The build runs on a copy; the extracted source stays untouched.
    check commands.anyIt("cp -a $extracted/." in it)
    check commands.allIt("cd $extracted" notin it)
    check commands.anyIt(it == "rm -rf $out/.flit-core-build")

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonFlitCoreSource")
    check artifacts.mapIt(it.artifactName) == @["python-flit-core"]
    check artifacts[0].kind == dakExecutable
