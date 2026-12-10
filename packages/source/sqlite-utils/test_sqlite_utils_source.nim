## Interface and build-step tests for the sqlite-utils source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("sqliteUtilsSource")
  buildSqliteUtilsSourcePackage()
  registeredShellActions("sqliteUtilsSource").mapIt(it.command)

suite "sqliteUtilsSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("sqliteUtilsSource")
    check spec.url == SqliteUtilsSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/sqlite_utils-" & SqliteUtilsVersion & ".tar.gz")
    check spec.hashHex == SqliteUtilsSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("sqliteUtilsSource")
    check versions.len == 1
    check versions[0].version == SqliteUtilsVersion
    check versions[0].sourceRevision == SqliteUtilsVersion
    check versions[0].sourceRepository == SqliteUtilsSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("sqliteUtilsSource") ==
      @SqliteUtilsNativeBuildDeps
    check registeredRuntimeDeps("sqliteUtilsSource") == @SqliteUtilsRuntimeDeps
    # Every module root the build copies is a declared catalog dependency.
    for dep in SqliteUtilsModuleDeps:
      check SqliteUtilsNativeBuildDeps.anyIt(it == dep or it.startsWith(dep & " "))
    # Nothing is compiled.
    for dep in SqliteUtilsNativeBuildDeps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("python-setuptools")

  test "assembles one tree from the sdist and its dependencies' module roots":
    let commands = buildCommands()
    check commands.anyIt(it == "cp -a $extracted/sqlite_utils $out/share/sqlite-utils/")
    let copyDeps = commands.filterIt(it.startsWith("for dep in "))
    check copyDeps.len == 1
    check copyDeps[0].contains(SqliteUtilsModuleDeps.join(" "))
    check copyDeps[0].contains("cp -a \"$root\"/. $out/share/sqlite-utils/")
    check commands.allIt("setup.py" notin it and "pip " notin it)

  test "installs the distribution metadata --version reads":
    let commands = buildCommands()
    check commands.anyIt(it == "cp $extracted/PKG-INFO " &
      "$out/share/sqlite-utils/sqlite_utils-4.2.2.dist-info/METADATA")
    check commands.anyIt(it == "cp $extracted/sqlite_utils.egg-info/entry_points.txt " &
      "$out/share/sqlite-utils/sqlite_utils-4.2.2.dist-info/")

  test "checks the assembled tree imports without writing bytecode":
    let commands = buildCommands()
    let checks = commands.filterIt(it.startsWith("python3 "))
    check checks.len == 1
    check checks[0].startsWith("python3 -I -B -c ")
    check checks[0].contains("import sqlite_utils.cli")
    check checks[0].endsWith(" $out/share/sqlite-utils")

  test "writes a relocatable launcher for the isolated interpreter":
    check SqliteUtilsLauncher[0] == "#!/bin/sh"
    check SqliteUtilsLauncher[1].startsWith("exec python3 -I -c ")
    check SqliteUtilsLauncher[1].contains("os.path.realpath(sys.argv[0])")
    check SqliteUtilsLauncher[1].contains("\"share\", \"sqlite-utils\"")
    check SqliteUtilsTree == "share/sqlite-utils"
    check SqliteUtilsLauncher[1].contains("from sqlite_utils.cli import cli")
    check SqliteUtilsLauncher[1].endsWith("\"$0\" \"$@\"")
    let commands = buildCommands()
    check sqliteUtilsLauncherCommand() in commands
    check sqliteUtilsLauncherCommand().endsWith(" > $out/bin/sqlite-utils")
    check "chmod +x $out/bin/sqlite-utils" in commands

  test "publishes the sqlite-utils command":
    let artifacts = registeredArtifacts("sqliteUtilsSource")
    check artifacts.mapIt(it.artifactName) == @["sqlite-utils"]
    check artifacts[0].kind == dakExecutable
