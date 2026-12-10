## Contract test for the ``sourceSansSource`` recipe.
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

suite "Source Sans 3 font recipe":

  test "pins upstream's release archive, fetched whole":
    let spec = registeredFetchSpec("sourceSansSource")
    check spec.packageName == "sourceSansSource"
    check spec.kind == dfkDataFile
    check spec.url == SourceSansArchiveUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == SourceSansArchiveSha256
    check spec.hashHex.len == 64

    let versions = registeredVersions("sourceSansSource")
    check versions.len == 1
    check versions[0].version == SourceSansVersion
    check versions[0].sourceRevision == "3.052R"
    check versions[0].sourceUrl == SourceSansArchiveUrl
    check versions[0].sourceRepository == "https://github.com/adobe-fonts/source-sans"

  test "declares the tools the install action runs":
    let native = registeredAuthoredNativeBuildDeps("sourceSansSource")
    check native.len > 0
    var hasPython = false
    for dep in native:
      if dep.startsWith("python3"):
        hasPython = true
    # ``python3 -m zipfile`` unpacks the archive; without it nothing is
    # installed.
    check hasPython
    check registeredBuildDeps("sourceSansSource").len == 0
    check registeredRuntimeDeps("sourceSansSource").len == 0

  test "declares one files artifact":
    let artifacts = registeredArtifacts("sourceSansSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "sourceSansSource"
    check artifacts[0].artifactName == "sourceSansFonts"
    check artifacts[0].kind == dakFiles
  test "records the rendered install command as its only shell action":
    let rows = registeredShellActions("sourceSansSource")
    check rows.len == 1
    check rows[0].packageName == "sourceSansSource"
    check rows[0].artifactName == "sourceSansFonts"
    check rows[0].command == sourceSansInstallCommand()

  test "unpacks the archive and installs the fonts under usr/share/fonts":
    let command = sourceSansInstallCommand()
    check command.startsWith("set -eu && rm -rf unpacked && python3 -m zipfile -e source unpacked")
    check "unpacked/OTF/*.otf" in command
    check "$out/usr/share/fonts/opentype/source-sans/" in command
    check command.endsWith("> $out/share/sourceSansFonts")
