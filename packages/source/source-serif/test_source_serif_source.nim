## Contract test for the ``sourceSerifSource`` recipe: the pinned desktop
## release archive, the fetch kind that keeps a zip whole and the three
## install directories Nixpkgs uses. It reads the recipe's registrations, not
## a build output, so it runs from any working directory.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const ExpectedUrl =
  "https://github.com/adobe-fonts/source-serif/releases/download/4.005R/source-serif-4.005_Desktop.zip"

suite "Source Serif 4 source recipe":
  test "pins the upstream desktop release archive":
    let spec = registeredFetchSpec("sourceSerifSource")
    check spec.packageName == "sourceSerifSource"
    check spec.url == ExpectedUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "549fdb8f9a682bd06944298621404969f6de77c2e422ff3b8244a1dcd6a0c425"
    let versions = registeredVersions("sourceSerifSource")
    check versions.len == 1
    check versions[0].version == "4.005"
    check versions[0].sourceRevision == "4.005R"
    check versions[0].sourceRepository ==
      "https://github.com/adobe-fonts/source-serif"

  test "the zip is fetched whole, not run through tar":
    check registeredFetchSpec("sourceSerifSource").kind == dfkDataFile

  test "unpacking needs an interpreter and no compiler":
    let deps = registeredNativeBuildDeps("sourceSerifSource")
    var interpreters = 0
    for dep in deps:
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    check registeredBuildDeps("sourceSerifSource").len == 0
    check registeredRuntimeDeps("sourceSerifSource").len == 0

  test "places OTF, TTF and variable OTF in Nixpkgs' three directories":
    let rows = registeredShellActions("sourceSerifSource")
    check rows.len == 2
    check rows[0].command == sourceSerifInstallCommand()
    let install = rows[0].command
    const root = "$out/unpacked/source-serif-4.005_Desktop"
    check "python3 -m zipfile -e $extracted/source" in install
    check ("cp " & root & "/OTF/*.otf $out/usr/share/fonts/opentype/source-serif/") in install
    check ("cp " & root & "/TTF/*.ttf $out/usr/share/fonts/truetype/source-serif/") in install
    check ("cp " & root & "/VAR/*.otf $out/usr/share/fonts/variable/source-serif/") in install
    # The variable web fonts stay out, as in Nixpkgs.
    check "WOFF" notin install
    check "share/sourceSerifFonts" in rows[1].command

  test "publishes one files artifact":
    let artifacts = registeredArtifacts("sourceSerifSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "sourceSerifFonts"
    check artifacts[0].kind == dakFiles
