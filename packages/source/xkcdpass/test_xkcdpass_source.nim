## Interface and build-step tests for the xkcdpass source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("xkcdpassSource")
  buildXkcdpassSourcePackage()
  registeredShellActions("xkcdpassSource").mapIt(it.command)

suite "xkcdpassSource source recipe":
  test "pins the PyPI 1.30.0 sdist":
    let spec = registeredFetchSpec("xkcdpassSource")
    check spec.url == XkcdpassSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/xkcdpass-1.30.0.tar.gz")
    check spec.hashHex == XkcdpassSourceSha256
    check spec.hashHex ==
      "8a3a6b60255da40d0e5c812458280278c82d2c1cb90e48afbd6777dbbf8795c3"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("xkcdpassSource")
    check versions.len == 1
    check versions[0].version == XkcdpassVersion
    check versions[0].version == "1.30.0"
    check versions[0].sourceRevision == XkcdpassVersion
    check versions[0].sourceUrl == XkcdpassSourceUrl
    check versions[0].sourceRepository == XkcdpassSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("xkcdpassSource") ==
      @XkcdpassNativeBuildDeps
    check registeredBuildDeps("xkcdpassSource").len == 0
    check registeredRuntimeDeps("xkcdpassSource") == @XkcdpassRuntimeDeps
    # Pure Python: no compiler and no library.
    check registeredAuthoredNativeBuildDeps("xkcdpassSource").allIt(
      not it.startsWith("gcc") and not it.startsWith("pkg-config"))

  test "builds with the catalog's setuptools and packaging on a copy":
    let commands = buildCommands()
    let build = commands.filterIt("setup()' build" in it)
    check build.len == 1
    check "$(python-setuptools)" in build[0]
    check "$(python-packaging)" in build[0]
    check "PYTHONDONTWRITEBYTECODE=1" in build[0]
    check "--build-lib $out/" & XkcdpassModuleRoot in build[0]
    check build[0].startsWith("cd $out/.xkcdpass-build/src && ")
    # setuptools writes egg-info and build/ beside the sources.
    check commands.anyIt("cp -a $extracted/. $out/.xkcdpass-build/src/" == it)
    check commands.allIt("cd $extracted" notin it)
    check commands.anyIt("rm -rf $out/.xkcdpass-build" == it)

  test "publishes the xkcdpass command, its word lists and its man page":
    let commands = buildCommands()
    check commands.anyIt("xkcdpass/static/eff-long" in it and "test -f" in it)
    check commands.anyIt(
      "cp $extracted/xkcdpass.1 $out/share/man/man1/xkcdpass.1" == it)
    let launcher = commands.filterIt("> $out/bin/xkcdpass" in it)
    check launcher.len == 1
    check "#!/bin/sh" in launcher[0]
    check "exec python3 -c" in launcher[0]
    check "from xkcdpass.xkcd_password import main" in launcher[0]
    check "$prefix/" & XkcdpassModuleRoot in launcher[0]
    check commands.anyIt("chmod +x $out/bin/xkcdpass" == it)
    let smoke = commands.filterIt("sh $out/bin/xkcdpass " in it)
    check smoke.len == 1
    check "PYTHONDONTWRITEBYTECODE=1" in smoke[0]
    check ">/dev/null" in smoke[0]

    let artifacts = registeredArtifacts("xkcdpassSource")
    check artifacts.mapIt(it.artifactName) == @["xkcdpass"]
    check artifacts[0].kind == dakExecutable
