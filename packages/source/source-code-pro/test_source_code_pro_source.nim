## Contract test for the ``sourceCodeProSource`` recipe: the pinned OpenType
## release archive, the fetch kind that keeps a zip whole and the
## unpack-and-place build. It reads the recipe's registrations, not a build
## output, so it runs from any working directory.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const ExpectedUrl =
  "https://github.com/adobe-fonts/source-code-pro/releases/download/" &
  "2.042R-u%2F1.062R-i%2F1.026R-vf/OTF-source-code-pro-2.042R-u_1.062R-i.zip"

suite "Source Code Pro source recipe":
  test "pins the upstream OpenType release archive":
    let spec = registeredFetchSpec("sourceCodeProSource")
    check spec.packageName == "sourceCodeProSource"
    check spec.url == ExpectedUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "754a2e3ebb945ae905d720ac5896b3b34acc9546dd6551ef9536869788629dae"
    let versions = registeredVersions("sourceCodeProSource")
    check versions.len == 1
    check versions[0].version == "2.042"
    check versions[0].sourceRevision == "2.042R-u/1.062R-i/1.026R-vf"
    check versions[0].sourceRepository ==
      "https://github.com/adobe-fonts/source-code-pro"

  test "the zip is fetched whole, not run through tar":
    check registeredFetchSpec("sourceCodeProSource").kind == dfkDataFile

  test "unpacking needs an interpreter and no compiler":
    let deps = registeredNativeBuildDeps("sourceCodeProSource")
    var interpreters = 0
    for dep in deps:
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    check registeredBuildDeps("sourceCodeProSource").len == 0
    check registeredRuntimeDeps("sourceCodeProSource").len == 0

  test "places the OpenType files under share/fonts/opentype":
    let rows = registeredShellActions("sourceCodeProSource")
    check rows.len == 2
    check rows[0].command == sourceCodeProInstallCommand()
    let install = rows[0].command
    check "python3 -m zipfile -e $extracted/source" in install
    check "cp $out/unpacked/OTF/*.otf" in install
    check "$out/usr/share/fonts/opentype/source-code-pro/" in install
    check "share/sourceCodeProFonts" in rows[1].command

  test "publishes one files artifact":
    let artifacts = registeredArtifacts("sourceCodeProSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "sourceCodeProFonts"
    check artifacts[0].kind == dakFiles
