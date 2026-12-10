## Contract test for the ``hackFontSource`` recipe.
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

suite "Hack font recipe":

  test "pins upstream's release archive, fetched whole":
    let spec = registeredFetchSpec("hackFontSource")
    check spec.packageName == "hackFontSource"
    check spec.kind == dfkDataFile
    check spec.url == HackFontArchiveUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == HackFontArchiveSha256
    check spec.hashHex.len == 64

    let versions = registeredVersions("hackFontSource")
    check versions.len == 1
    check versions[0].version == HackFontVersion
    check versions[0].sourceRevision == "v3.003"
    check versions[0].sourceUrl == HackFontArchiveUrl
    check versions[0].sourceRepository == "https://github.com/source-foundry/Hack"

  test "declares the tools the install action runs":
    let native = registeredAuthoredNativeBuildDeps("hackFontSource")
    check native.len > 0
    var hasPython = false
    for dep in native:
      if dep.startsWith("python3"):
        hasPython = true
    # ``python3 -m zipfile`` unpacks the archive; without it nothing is
    # installed.
    check hasPython
    check registeredBuildDeps("hackFontSource").len == 0
    check registeredRuntimeDeps("hackFontSource").len == 0

  test "declares one files artifact":
    let artifacts = registeredArtifacts("hackFontSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "hackFontSource"
    check artifacts[0].artifactName == "hackFonts"
    check artifacts[0].kind == dakFiles
  test "records the rendered install command as its only shell action":
    let rows = registeredShellActions("hackFontSource")
    check rows.len == 1
    check rows[0].packageName == "hackFontSource"
    check rows[0].artifactName == "hackFonts"
    check rows[0].command == hackFontInstallCommand()

  test "unpacks the archive and installs the fonts under usr/share/fonts":
    let command = hackFontInstallCommand()
    check command.startsWith("set -eu && rm -rf unpacked && python3 -m zipfile -e source unpacked")
    check "unpacked/ttf/*.ttf" in command
    check "$out/usr/share/fonts/truetype/hack-font/" in command
    check command.endsWith("> $out/share/hackFonts")
