## Interface and build-step tests for the tabulate source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "pythonTabulateSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonTabulateSource")
    check spec.url == TabulateSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/tabulate-" & TabulateVersion & ".tar.gz")
    check spec.hashHex == TabulateSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonTabulateSource")
    check versions.len == 1
    check versions[0].version == TabulateVersion
    check versions[0].sourceRevision == "v" & TabulateVersion
    check versions[0].sourceRepository == TabulateSourceRepository

  test "copies the package and the metadata its version comes from, unbuilt":
    check registeredAuthoredNativeBuildDeps("pythonTabulateSource").len == 0
    resetDslPortShellStateForPackage("pythonTabulateSource")
    buildPythonTabulateSourcePackage()
    let commands = registeredShellActions("pythonTabulateSource").mapIt(it.command)
    check commands.anyIt(
      it == "cp -a $extracted/tabulate $out/share/python-modules/")
    # `tabulate.__version__` is `importlib.metadata.version("tabulate")`.
    check commands.anyIt(it == "cp $extracted/PKG-INFO " &
      "$out/share/python-modules/tabulate-0.10.0.dist-info/METADATA")
    check commands.allIt("setup.py" notin it)

  test "drops the world-writable modes the sdist records":
    resetDslPortShellStateForPackage("pythonTabulateSource")
    buildPythonTabulateSourcePackage()
    let commands = registeredShellActions("pythonTabulateSource").mapIt(it.command)
    let normalize = commands.find("chmod -R go-w $out/share/python-modules")
    check normalize >= 0
    # After both copies, so it covers the package and the metadata.
    check normalize > commands.find(
      "cp -a $extracted/tabulate $out/share/python-modules/")
    check normalize > commands.find("cp $extracted/PKG-INFO " &
      "$out/share/python-modules/tabulate-0.10.0.dist-info/METADATA")

  test "needs nothing outside the standard library at run time":
    # The `widechars` extra (wcwidth) is optional and not in this catalog.
    check registeredRuntimeDeps("pythonTabulateSource").len == 0

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonTabulateSource")
    check artifacts.mapIt(it.artifactName) == @["python-tabulate"]
    check artifacts[0].kind == dakExecutable
