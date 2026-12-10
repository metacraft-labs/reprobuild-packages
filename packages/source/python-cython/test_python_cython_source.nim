## Interface and build-step tests for the Cython source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/python-cython/repro" as cythonInterface

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonCythonSource")
  buildPythonCythonSourcePackage()
  registeredShellActions("pythonCythonSource").mapIt(it.command)

suite "pythonCythonSource source recipe":
  test "the canonical interface names the module-root command":
    discard cythonInterface.python_cython
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "python-cython":
        found = true
        check pkg.executables.len == 1
    check found

  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonCythonSource")
    check spec.url == CythonSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/cython-" & CythonVersion & ".tar.gz")
    check spec.hashHex == CythonSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonCythonSource")
    check versions.len == 1
    check versions[0].version == CythonVersion
    check versions[0].sourceRevision == CythonVersion
    check versions[0].sourceRepository == CythonSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("pythonCythonSource") ==
      @CythonNativeBuildDeps
    for dep in ["python-build", "python-setuptools", "python-installer",
        "gcc >=11"]:
      check dep in registeredAuthoredNativeBuildDeps("pythonCythonSource")
    check registeredRuntimeDeps("pythonCythonSource") == @CythonRuntimeDeps

  test "builds a wheel through the PEP 517 frontend with setuptools":
    let commands = buildCommands()
    let wheel = commands.filterIt("python3 -m build --wheel" in it)
    check wheel.len == 1
    check "--no-isolation --skip-dependency-check" in wheel[0]
    check "$(python-build)" in wheel[0]
    check "$(python-setuptools)" in wheel[0]
    check "--outdir $out/share/python-wheels" in wheel[0]
    # setuptools writes build/ beside the sources, so the build uses a copy.
    check commands.anyIt("cp -a $extracted/." in it)
    check commands.allIt("cd $extracted" notin it)
    check commands.anyIt(it == "rm -rf $out/.cython-build")
    check commands.anyIt("expected one Cython wheel" in it)
    check commands.allIt("pip" notin it and "setup.py" notin it)

  test "compiles the accelerators unless the option turns them off":
    let wheel = buildCommands().filterIt("python3 -m build --wheel" in it)
    check wheel.len == 1
    when pythonCythonCompiled:
      check "NO_CYTHON_COMPILE" notin wheel[0]
    else:
      check "NO_CYTHON_COMPILE=true" in wheel[0]

  test "installs with the catalog's installer and smoke-runs the compiler":
    let commands = buildCommands()
    let install = commands.filterIt("from installer import install" in it)
    check install.len == 1
    check "PYTHONPATH=\"$(python-installer)\"" in install[0]
    check "$out/share/python-wheels/cython-" & CythonVersion & "-*.whl" in install[0]
    check commands.anyIt("python3 -m cython --version" in it)

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonCythonSource")
    check artifacts.mapIt(it.artifactName) == @["python-cython"]
    check artifacts[0].kind == dakExecutable
