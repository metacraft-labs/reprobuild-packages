## Contract test for the ``firaCodeSource`` recipe.
##
## It pins what the recipe declares, not a build: the exact release archive
## (URL, SHA-256, fetched whole), the ``versions:`` row, the tools the build
## runs, the single ``files`` artifact, and the one shell action that unpacks
## the archive and copies the fonts into ``usr/share/fonts``. The shell action
## is compared with the recipe's own renderer, so the build and the test
## cannot disagree about where the fonts go. No mocks: the assertions read the
## real DSL registries the recipe module fills at import.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

suite "Fira Code font recipe":

  test "pins upstream's release archive, fetched whole":
    let spec = registeredFetchSpec("firaCodeSource")
    check spec.packageName == "firaCodeSource"
    check spec.kind == dfkDataFile
    check spec.url == FiraCodeArchiveUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == FiraCodeArchiveSha256
    check spec.hashHex.len == 64

    let versions = registeredVersions("firaCodeSource")
    check versions.len == 1
    check versions[0].version == FiraCodeVersion
    check versions[0].sourceRevision == "6.2"
    check versions[0].sourceUrl == FiraCodeArchiveUrl
    check versions[0].sourceRepository == "https://github.com/tonsky/FiraCode"

  test "declares the tools the install action runs":
    let native = registeredAuthoredNativeBuildDeps("firaCodeSource")
    check native.len > 0
    var hasPython = false
    for dep in native:
      if dep.startsWith("python3"):
        hasPython = true
    # ``python3 -m zipfile`` unpacks the archive; without it nothing is
    # installed.
    check hasPython
    check registeredBuildDeps("firaCodeSource").len == 0
    check registeredRuntimeDeps("firaCodeSource").len == 0

  test "declares one files artifact":
    let artifacts = registeredArtifacts("firaCodeSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "firaCodeSource"
    check artifacts[0].artifactName == "firaCodeFonts"
    check artifacts[0].kind == dakFiles
  test "the variableFont option defaults as Nixpkgs does":
    check readConfigurable[bool](FiraCodeVariableFontConfigKey) == true
    check firaCodeVariableFontRequested() == true
  test "records the rendered install command as its only shell action":
    let rows = registeredShellActions("firaCodeSource")
    check rows.len == 1
    check rows[0].packageName == "firaCodeSource"
    check rows[0].artifactName == "firaCodeFonts"
    check rows[0].command == firaCodeInstallCommand()

  test "unpacks the archive and installs the fonts under usr/share/fonts":
    let command = firaCodeInstallCommand()
    check command.startsWith("set -eu && rm -rf unpacked && python3 -m zipfile -e source unpacked")
    check command.endsWith("> $out/share/firaCodeFonts")

  test "the variableFont option selects the installed files":
    let on = firaCodeInstallCommand(variableFont = true)
    let off = firaCodeInstallCommand(variableFont = false)
    check "unpacked/variable_ttf/FiraCode-VF.ttf" in on
    check "unpacked/variable_ttf/FiraCode-VF.ttf" notin off
    check "$out/usr/share/fonts/truetype/fira-code/" in on
    check "unpacked/ttf/*.ttf" in off
    check "unpacked/ttf/*.ttf" notin on
    check firaCodeInstallCommand() == firaCodeInstallCommand(variableFont = true)
