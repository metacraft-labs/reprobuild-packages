## Interface and build-step tests for the pyproject-hooks source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonPyprojectHooksSource")
  buildPythonPyprojectHooksSourcePackage()
  registeredShellActions("pythonPyprojectHooksSource").mapIt(it.command)

suite "pythonPyprojectHooksSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonPyprojectHooksSource")
    check spec.url == PyprojectHooksSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/pyproject_hooks-" & PyprojectHooksVersion & ".tar.gz")
    check spec.hashHex == PyprojectHooksSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonPyprojectHooksSource")
    check versions.len == 1
    check versions[0].version == PyprojectHooksVersion
    check versions[0].sourceRevision == PyprojectHooksVersion
    check versions[0].sourceRepository == PyprojectHooksSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("pythonPyprojectHooksSource") ==
      @PyprojectHooksNativeBuildDeps
    # No run-time Python dependencies, as upstream declares.
    check registeredRuntimeDeps("pythonPyprojectHooksSource") ==
      @PyprojectHooksRuntimeDeps

  test "builds with flit_core and installs with the catalog's installer":
    let commands = buildCommands()
    let wheel = commands.filterIt("-m flit_core.wheel" in it)
    check wheel.len == 1
    check "PYTHONPATH=\"$(python-flit-core)\"" in wheel[0]
    check "--outdir $out/share/python-wheels" in wheel[0]
    let install = commands.filterIt("from installer import install" in it)
    check install.len == 1
    check "PYTHONPATH=\"$(python-installer)\"" in install[0]
    check install[0].endsWith("$out/share/python-wheels/" & PyprojectHooksWheel)
    check commands.allIt("pip" notin it and "setup.py" notin it)
    check commands.anyIt("cp -a $extracted/." in it)
    check commands.allIt("cd $extracted" notin it)
    check commands.anyIt(it == "rm -rf $out/.pyproject-hooks-build")
    check commands.anyIt("import pyproject_hooks" in it)

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonPyprojectHooksSource")
    check artifacts.mapIt(it.artifactName) == @["python-pyproject-hooks"]
    check artifacts[0].kind == dakExecutable
