## Contract test for the ``sourceSansSource`` recipe: the pinned OpenType
## release archive, the fetch kind that keeps a zip whole and the
## unpack-and-place build. It reads the recipe's registrations, not a build
## output, so it runs from any working directory.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const ExpectedUrl =
  "https://github.com/adobe-fonts/source-sans/releases/download/3.052R/OTF-source-sans-3.052R.zip"

suite "Source Sans 3 source recipe":
  test "pins the upstream OpenType release archive":
    let spec = registeredFetchSpec("sourceSansSource")
    check spec.packageName == "sourceSansSource"
    check spec.url == ExpectedUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "a4ebbdea20b08ccbd7bf3665a9462454eefdd01d9a6307129d3b3d4672981074"
    let versions = registeredVersions("sourceSansSource")
    check versions.len == 1
    check versions[0].version == "3.052"
    check versions[0].sourceRevision == "3.052R"
    check versions[0].sourceRepository ==
      "https://github.com/adobe-fonts/source-sans"

  test "the zip is fetched whole, not run through tar":
    check registeredFetchSpec("sourceSansSource").kind == dfkDataFile

  test "unpacking needs an interpreter and no compiler":
    let deps = registeredNativeBuildDeps("sourceSansSource")
    var interpreters = 0
    for dep in deps:
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    check registeredBuildDeps("sourceSansSource").len == 0
    check registeredRuntimeDeps("sourceSansSource").len == 0

  test "places only the OpenType fonts, not the archive's macOS metadata":
    let rows = registeredShellActions("sourceSansSource")
    check rows.len == 2
    check rows[0].command == sourceSansInstallCommand()
    let install = rows[0].command
    check "python3 -m zipfile -e $extracted/source" in install
    # `*.otf` is what keeps `OTF/.DS_Store` and `__MACOSX/` out.
    check "cp $out/unpacked/OTF/*.otf" in install
    check "$out/usr/share/fonts/opentype/source-sans/" in install
    check "rm -rf $out/unpacked" in install
    check "share/sourceSansFonts" in rows[1].command

  test "publishes one files artifact":
    let artifacts = registeredArtifacts("sourceSansSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "sourceSansFonts"
    check artifacts[0].kind == dakFiles
