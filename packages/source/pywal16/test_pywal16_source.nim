## Contract tests for the pywal16 source recipe: the pinned PyPI sdist,
## the `pywal` package tree installed as it is, and the relocatable `wal`
## launcher.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  registeredShellActions("pywal16Source").mapIt(it.command)

suite "pywal16Source source recipe":
  test "pins the PyPI 3.8.15 sdist":
    let spec = registeredFetchSpec("pywal16Source")
    check spec.packageName == "pywal16Source"
    check spec.url == Pywal16SourceUrl
    check spec.url.endsWith("/pywal16-3.8.15.tar.gz")
    check spec.hashHex == Pywal16SourceHash
    check spec.hashHex ==
      "aa01949f21e9a2a3d72305f19c5e366df81da9806ad3321da294d68b48d6ddd0"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pywal16Source")
    check versions.len == 1
    check versions[0].version == Pywal16Version
    check versions[0].sourceRevision == "3.8.15"
    check versions[0].sourceUrl == Pywal16SourceUrl
    check versions[0].sourceRepository == Pywal16SourceRepository

  test "copies files at build time and needs python3 3.11+ to run":
    check registeredAuthoredNativeBuildDeps("pywal16Source") ==
      @Pywal16NativeBuildDeps
    check registeredRuntimeDeps("pywal16Source") == @Pywal16RuntimeDeps
    check "python3 >=3.11" in registeredRuntimeDeps("pywal16Source")
    # ImageMagick is a run-time need of the default backend only, and the
    # optional Python backends are not offered: nothing else is declared.
    for dep in registeredNativeBuildDeps("pywal16Source") &
        registeredRuntimeDeps("pywal16Source"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("python-")
      check not dep.toLowerAscii.contains("magick")
      check not dep.contains("colorthief")

  test "installs the sdist's pywal tree as it is":
    let commands = buildCommands()
    check commands.anyIt(
      it == "cp -a $extracted/pywal $out/" & Pywal16ModuleRoot & "/")
    # setup.py would drop the package data under the catalog's setuptools,
    # so the build never runs it, nor any Python.
    check commands.allIt("setup.py" notin it)
    check commands.allIt("python3" notin it or "exec python3 -B" in it)
    check commands.allIt("cd $extracted" notin it)
    # The colour schemes and templates are package data; a build that
    # dropped them would leave `wal` unable to export anything.
    check commands.anyIt("pywal/colorschemes/dark" in it and
      "pywal/templates" in it and "pywal/backends/wal.py" in it)

  test "publishes the wal launcher and the man page":
    let artifacts = registeredArtifacts("pywal16Source")
    check artifacts.mapIt(it.artifactName) == @["wal"]
    check artifacts[0].kind == dakExecutable

    let commands = buildCommands()
    let launcher = commands.filterIt(it.endsWith("> $out/bin/wal"))
    check launcher.len == 1
    check "WAL_BIN_DIR=${0%%/*}" in launcher[0]
    check "dirname" notin launcher[0]
    check "/../" & Pywal16ModuleRoot in launcher[0]
    check "exec python3 -B -m pywal" in launcher[0]
    check commands.anyIt(it == "chmod 755 $out/bin/wal")
    check commands.anyIt(
      "cp $extracted/data/man/man1/wal.1 $out/share/man/man1/wal.1" in it)

    let rows = registeredShellActions("pywal16Source")
    for index, row in rows:
      check row.packageName == "pywal16Source"
      check row.artifactName == "wal"
      check row.id == "pywal16Source-wal-" & $(index + 1)
