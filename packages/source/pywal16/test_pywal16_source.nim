## Contract tests for the pywal16 source recipe: the pinned PyPI sdist,
## the setuptools build on a scratch copy, and the relocatable `wal`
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

  test "builds with the catalog's python3, setuptools and packaging":
    check registeredAuthoredNativeBuildDeps("pywal16Source") ==
      @Pywal16NativeBuildDeps
    check "python3 >=3.11" in registeredAuthoredNativeBuildDeps("pywal16Source")
    check registeredRuntimeDeps("pywal16Source") == @Pywal16RuntimeDeps
    # ImageMagick is a run-time need of the default backend only, and the
    # optional Python backends are not offered: nothing else is declared.
    for dep in registeredNativeBuildDeps("pywal16Source") &
        registeredRuntimeDeps("pywal16Source"):
      check not dep.startsWith("gcc")
      check not dep.toLowerAscii.contains("magick")
      check not dep.contains("colorthief")

  test "runs upstream's setup.py build on a copy of the source":
    let commands = buildCommands()
    let build = commands.filterIt("setup.py build" in it)
    check build.len == 1
    check "$(python-setuptools)" in build[0]
    check "$(python-packaging)" in build[0]
    check "PYTHONDONTWRITEBYTECODE=1" in build[0]
    check "--build-lib $out/" & Pywal16ModuleRoot in build[0]
    check build[0].startsWith("cd $out/.pywal16-build/src && ")
    check commands.anyIt("cp -a $extracted/. $out/.pywal16-build/src/" == it)
    check commands.allIt("cd $extracted" notin it)
    check commands.anyIt("rm -rf $out/.pywal16-build" == it)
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
