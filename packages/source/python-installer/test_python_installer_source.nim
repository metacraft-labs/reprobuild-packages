## Interface and build-step tests for the installer source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonInstallerSource")
  buildPythonInstallerSourcePackage()
  registeredShellActions("pythonInstallerSource").mapIt(it.command)

suite "pythonInstallerSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonInstallerSource")
    check spec.url == InstallerSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/installer-" & InstallerVersion & ".tar.gz")
    check spec.hashHex == InstallerSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonInstallerSource")
    check versions.len == 1
    check versions[0].version == InstallerVersion
    check versions[0].sourceRevision == InstallerVersion
    check versions[0].sourceRepository == InstallerSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("pythonInstallerSource") ==
      @InstallerNativeBuildDeps
    check "python-flit-core" in registeredAuthoredNativeBuildDeps(
      "pythonInstallerSource")
    check registeredRuntimeDeps("pythonInstallerSource") ==
      @InstallerRuntimeDeps

  test "builds the wheel with flit_core and installs it with itself":
    let commands = buildCommands()
    let wheel = commands.filterIt("-m flit_core.wheel" in it)
    check wheel.len == 1
    check "PYTHONPATH=\"$(python-flit-core)\"" in wheel[0]
    check "--outdir $out/share/python-wheels" in wheel[0]
    check "SOURCE_DATE_EPOCH=" in wheel[0]
    let install = commands.filterIt("from installer import install" in it)
    check install.len == 1
    # Installer runs from its own copied source tree, not from a pip.
    check "PYTHONPATH=\"$out/.installer-build/src/src\"" in install[0]
    check install[0].endsWith("$out/share/python-wheels/" & InstallerWheel)
    check "'purelib': mods, 'platlib': mods" in install[0]
    check "/share/python-modules" in install[0]
    check commands.allIt("pip" notin it and "setup.py" notin it)
    check commands.anyIt("cp -a $extracted/." in it)
    check commands.allIt("cd $extracted" notin it)
    check commands.anyIt(it == "rm -rf $out/.installer-build")
    check commands.anyIt("import installer, installer.destinations" in it)

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonInstallerSource")
    check artifacts.mapIt(it.artifactName) == @["python-installer"]
    check artifacts[0].kind == dakExecutable
