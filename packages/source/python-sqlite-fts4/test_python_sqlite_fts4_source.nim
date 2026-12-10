## Interface and build-step tests for the sqlite-fts4 source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "pythonSqliteFts4Source source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonSqliteFts4Source")
    check spec.url == SqliteFts4SourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/sqlite-fts4-" & SqliteFts4Version & ".tar.gz")
    check spec.hashHex == SqliteFts4SourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonSqliteFts4Source")
    check versions.len == 1
    check versions[0].version == SqliteFts4Version
    check versions[0].sourceRepository == SqliteFts4SourceRepository

  test "copies the package and its metadata without building it":
    check registeredAuthoredNativeBuildDeps("pythonSqliteFts4Source").len == 0
    resetDslPortShellStateForPackage("pythonSqliteFts4Source")
    buildPythonSqliteFts4SourcePackage()
    let commands = registeredShellActions("pythonSqliteFts4Source").mapIt(it.command)
    check commands.anyIt(
      it == "cp -a $extracted/sqlite_fts4 $out/share/python-modules/")
    check commands.anyIt(it == "cp $extracted/PKG-INFO " &
      "$out/share/python-modules/sqlite_fts4-1.0.3.dist-info/METADATA")
    check commands.allIt("setup.py" notin it)

  test "needs nothing outside the standard library at run time":
    check registeredRuntimeDeps("pythonSqliteFts4Source").len == 0

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonSqliteFts4Source")
    check artifacts.mapIt(it.artifactName) == @["python-sqlite-fts4"]
    check artifacts[0].kind == dakExecutable
