## Contract test for the ``sourceCodeProSource`` recipe.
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

suite "Source Code Pro font recipe":

  test "pins upstream's release archive, fetched whole":
    let spec = registeredFetchSpec("sourceCodeProSource")
    check spec.packageName == "sourceCodeProSource"
    check spec.kind == dfkDataFile
    check spec.url == SourceCodeProArchiveUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == SourceCodeProArchiveSha256
    check spec.hashHex.len == 64

    let versions = registeredVersions("sourceCodeProSource")
    check versions.len == 1
    check versions[0].version == SourceCodeProVersion
    check versions[0].sourceRevision == "2.042R-u/1.062R-i/1.026R-vf"
    check versions[0].sourceUrl == SourceCodeProArchiveUrl
    check versions[0].sourceRepository == "https://github.com/adobe-fonts/source-code-pro"

  test "declares the tools the install action runs":
    let native = registeredAuthoredNativeBuildDeps("sourceCodeProSource")
    check native.len > 0
    var hasPython = false
    for dep in native:
      if dep.startsWith("python3"):
        hasPython = true
    # ``python3 -m zipfile`` unpacks the archive; without it nothing is
    # installed.
    check hasPython
    check registeredBuildDeps("sourceCodeProSource").len == 0
    check registeredRuntimeDeps("sourceCodeProSource").len == 0

  test "declares one files artifact":
    let artifacts = registeredArtifacts("sourceCodeProSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "sourceCodeProSource"
    check artifacts[0].artifactName == "sourceCodeProFonts"
    check artifacts[0].kind == dakFiles
  test "records the rendered install command as its only shell action":
    let rows = registeredShellActions("sourceCodeProSource")
    check rows.len == 1
    check rows[0].packageName == "sourceCodeProSource"
    check rows[0].artifactName == "sourceCodeProFonts"
    check rows[0].command == sourceCodeProInstallCommand()

  test "unpacks the archive and installs the fonts under usr/share/fonts":
    let command = sourceCodeProInstallCommand()
    check command.startsWith("set -eu && rm -rf unpacked && python3 -m zipfile -e source unpacked")
    check "unpacked/OTF/*.otf" in command
    check "$out/usr/share/fonts/opentype/source-code-pro/" in command
    check command.endsWith("> $out/share/sourceCodeProFonts")
