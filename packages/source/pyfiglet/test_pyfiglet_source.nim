## Contract tests for the pyfiglet source recipe: the pinned PyPI sdist,
## the setuptools build on a scratch copy, and the relocatable launcher.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  registeredShellActions("pyfigletSource").mapIt(it.command)

suite "pyfigletSource source recipe":
  test "pins the PyPI 1.0.4 sdist":
    let spec = registeredFetchSpec("pyfigletSource")
    check spec.packageName == "pyfigletSource"
    check spec.url == PyfigletSourceUrl
    check spec.url.endsWith("/pyfiglet-1.0.4.tar.gz")
    check spec.hashHex == PyfigletSourceHash
    check spec.hashHex ==
      "db9c9940ed1bf3048deff534ed52ff2dafbbc2cd7610b17bb5eca1df6d4278ef"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pyfigletSource")
    check versions.len == 1
    check versions[0].version == PyfigletVersion
    check versions[0].sourceRevision == "1.0.4"
    check versions[0].sourceUrl == PyfigletSourceUrl
    check versions[0].sourceRepository == PyfigletSourceRepository

  test "builds with the catalog's python3, setuptools and packaging":
    check registeredAuthoredNativeBuildDeps("pyfigletSource") ==
      @PyfigletNativeBuildDeps
    check registeredRuntimeDeps("pyfigletSource") == @PyfigletRuntimeDeps
    # Pure Python: a compiler here would mean the package had grown an
    # extension module and stopped being this recipe.
    for dep in registeredNativeBuildDeps("pyfigletSource"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")

  test "runs upstream's setup.py build on a copy of the source":
    let commands = buildCommands()
    let build = commands.filterIt("setup.py build" in it)
    check build.len == 1
    check "$(python-setuptools)" in build[0]
    check "$(python-packaging)" in build[0]
    check "PYTHONDONTWRITEBYTECODE=1" in build[0]
    check "--build-lib $out/" & PyfigletModuleRoot in build[0]
    check build[0].startsWith("cd $out/.pyfiglet-build/src && ")
    # setuptools writes egg-info and build/ beside setup.py, so the
    # extracted source is never the working directory.
    check commands.anyIt("cp -a $extracted/. $out/.pyfiglet-build/src/" == it)
    check commands.allIt("cd $extracted" notin it)
    check commands.anyIt("rm -rf $out/.pyfiglet-build" == it)
    check commands.anyIt("pyfiglet/fonts/standard.flf" in it and
      "expected the pyfiglet package and its fonts" in it)

  test "publishes the pyfiglet launcher and the man page":
    let artifacts = registeredArtifacts("pyfigletSource")
    check artifacts.mapIt(it.artifactName) == @["pyfiglet"]
    check artifacts[0].kind == dakExecutable

    let commands = buildCommands()
    let launcher = commands.filterIt(it.endsWith("> $out/bin/pyfiglet"))
    check launcher.len == 1
    # printf's format string doubles the percent of `${0%/*}`.
    check "PYFIGLET_BIN_DIR=${0%%/*}" in launcher[0]
    check "dirname" notin launcher[0]
    check "/../" & PyfigletModuleRoot in launcher[0]
    check "exec python3 -B -m pyfiglet" in launcher[0]
    check commands.anyIt(it == "chmod 755 $out/bin/pyfiglet")
    check commands.anyIt(
      "cp $extracted/doc/pyfiglet.1 $out/share/man/man1/pyfiglet.1" in it)

    let rows = registeredShellActions("pyfigletSource")
    for index, row in rows:
      check row.packageName == "pyfigletSource"
      check row.artifactName == "pyfiglet"
      check row.id == "pyfigletSource-pyfiglet-" & $(index + 1)
