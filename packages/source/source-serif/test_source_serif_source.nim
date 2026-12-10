## Contract test for the ``sourceSerifSource`` recipe.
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

suite "Source Serif 4 font recipe":

  test "pins upstream's release archive, fetched whole":
    let spec = registeredFetchSpec("sourceSerifSource")
    check spec.packageName == "sourceSerifSource"
    check spec.kind == dfkDataFile
    check spec.url == SourceSerifArchiveUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == SourceSerifArchiveSha256
    check spec.hashHex.len == 64

    let versions = registeredVersions("sourceSerifSource")
    check versions.len == 1
    check versions[0].version == SourceSerifVersion
    check versions[0].sourceRevision == "4.005R"
    check versions[0].sourceUrl == SourceSerifArchiveUrl
    check versions[0].sourceRepository == "https://github.com/adobe-fonts/source-serif"

  test "declares the tools the install action runs":
    let native = registeredAuthoredNativeBuildDeps("sourceSerifSource")
    check native.len > 0
    var hasPython = false
    for dep in native:
      if dep.startsWith("python3"):
        hasPython = true
    # ``python3 -m zipfile`` unpacks the archive; without it nothing is
    # installed.
    check hasPython
    check registeredBuildDeps("sourceSerifSource").len == 0
    check registeredRuntimeDeps("sourceSerifSource").len == 0

  test "declares one files artifact":
    let artifacts = registeredArtifacts("sourceSerifSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "sourceSerifSource"
    check artifacts[0].artifactName == "sourceSerifFonts"
    check artifacts[0].kind == dakFiles
  test "records the rendered install command as its only shell action":
    let rows = registeredShellActions("sourceSerifSource")
    check rows.len == 1
    check rows[0].packageName == "sourceSerifSource"
    check rows[0].artifactName == "sourceSerifFonts"
    check rows[0].command == sourceSerifInstallCommand()

  test "unpacks the archive and installs the fonts under usr/share/fonts":
    let command = sourceSerifInstallCommand()
    check command.startsWith("set -eu && rm -rf unpacked && python3 -m zipfile -e source unpacked")
    check "unpacked/source-serif-4.005_Desktop/OTF/*.otf" in command
    check "unpacked/source-serif-4.005_Desktop/TTF/*.ttf" in command
    check "unpacked/source-serif-4.005_Desktop/VAR/*.otf" in command
    check "$out/usr/share/fonts/opentype/source-serif/" in command
    check "$out/usr/share/fonts/truetype/source-serif/" in command
    check "$out/usr/share/fonts/variable/source-serif/" in command
    check "cp unpacked/source-serif-4.005_Desktop/LICENSE.md $out/usr/share/licenses/source-serif/" in command
    check command.endsWith("> $out/share/sourceSerifFonts")
