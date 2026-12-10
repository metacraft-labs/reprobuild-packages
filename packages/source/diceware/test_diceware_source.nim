## Interface and build-step tests for the diceware source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("dicewareSource")
  buildDicewareSourcePackage()
  registeredShellActions("dicewareSource").mapIt(it.command)

suite "dicewareSource source recipe":
  test "pins the PyPI 1.0.1 sdist":
    let spec = registeredFetchSpec("dicewareSource")
    check spec.url == DicewareSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/diceware-1.0.1.tar.gz")
    check spec.hashHex == DicewareSourceSha256
    check spec.hashHex ==
      "54b690809f0c56ab3085a18e15a0c3804d4a0d127f38aef0b5cf5f859d0f6639"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("dicewareSource")
    check versions.len == 1
    check versions[0].version == DicewareVersion
    check versions[0].version == "1.0.1"
    check versions[0].sourceRevision == DicewareVersion
    check versions[0].sourceUrl == DicewareSourceUrl
    check versions[0].sourceRepository == DicewareSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("dicewareSource") ==
      @DicewareNativeBuildDeps
    check registeredBuildDeps("dicewareSource").len == 0
    check registeredRuntimeDeps("dicewareSource") == @DicewareRuntimeDeps
    # Upstream 1.0.1 imports nothing outside the standard library.
    check registeredRuntimeDeps("dicewareSource").allIt(
      not it.startsWith("python-"))
    check registeredAuthoredNativeBuildDeps("dicewareSource").allIt(
      not it.startsWith("gcc") and not it.startsWith("python-"))

  test "installs the package tree the way the catalog's Python recipes do":
    let commands = buildCommands()
    check commands.anyIt(
      "cp -a $extracted/diceware $out/" & DicewareModuleRoot & "/" == it)
    # The catalog's setuptools root has no distribution metadata, so a
    # setuptools build would fall back to distutils and drop the word lists.
    check commands.allIt("setup()" notin it and "setup.py" notin it)
    check commands.allIt("$(python-setuptools)" notin it)
    check commands.anyIt("diceware/wordlists/wordlist_en_eff.txt" in it and "test -f" in it)

  test "publishes the diceware command, its word lists and its man page":
    let commands = buildCommands()
    check commands.anyIt("diceware/wordlists/wordlist_en_eff.txt" in it and
      "test -f" in it)
    check commands.anyIt(
      "cp $extracted/diceware.1 $out/share/man/man1/diceware.1" == it)
    let launcher = commands.filterIt("> $out/bin/diceware" in it)
    check launcher.len == 1
    check "#!/bin/sh" in launcher[0]
    check "exec python3 -c" in launcher[0]
    check "from diceware import main" in launcher[0]
    check "$prefix/" & DicewareModuleRoot in launcher[0]
    check commands.anyIt("chmod +x $out/bin/diceware" == it)
    let smoke = commands.filterIt("sh $out/bin/diceware --version" in it)
    check smoke.len == 1
    check "'diceware 1.0.1'*)" in smoke[0]
    check "PYTHONDONTWRITEBYTECODE=1" in smoke[0]

    let artifacts = registeredArtifacts("dicewareSource")
    check artifacts.mapIt(it.artifactName) == @["diceware"]
    check artifacts[0].kind == dakExecutable
