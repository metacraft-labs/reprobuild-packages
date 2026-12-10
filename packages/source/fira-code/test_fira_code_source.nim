## Contract test for the ``firaCodeSource`` recipe: the pinned release
## archive, the fetch kind that keeps a zip whole, the unpack-and-place build
## and the ``useVariableFont`` option. It reads the recipe's registrations,
## not a build output, so it runs from any working directory.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const ExpectedUrl =
  "https://github.com/tonsky/FiraCode/releases/download/6.2/Fira_Code_v6.2.zip"

suite "Fira Code source recipe":
  test "pins the upstream release archive":
    let spec = registeredFetchSpec("firaCodeSource")
    check spec.packageName == "firaCodeSource"
    check spec.url == ExpectedUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "0949915ba8eb24d89fd93d10a7ff623f42830d7c5ffc3ecbf960e4ecad3e3e79"
    let versions = registeredVersions("firaCodeSource")
    check versions.len == 1
    check versions[0].version == "6.2"
    check versions[0].sourceRevision == "6.2"
    check versions[0].sourceRepository == "https://github.com/tonsky/FiraCode"

  test "the zip is fetched whole, not run through tar":
    check registeredFetchSpec("firaCodeSource").kind == dfkDataFile

  test "unpacking needs an interpreter and no compiler":
    let deps = registeredNativeBuildDeps("firaCodeSource")
    var interpreters = 0
    for dep in deps:
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    check registeredBuildDeps("firaCodeSource").len == 0
    check registeredRuntimeDeps("firaCodeSource").len == 0

  test "installs the variable font by default, as Nixpkgs does":
    let rows = registeredShellActions("firaCodeSource")
    check rows.len == 2
    check rows[0].command == firaCodeInstallCommand(useVariableFont = true)
    let install = rows[0].command
    check "python3 -m zipfile -e $extracted/source" in install
    check "cp $out/unpacked/variable_ttf/*.ttf" in install
    check "$out/usr/share/fonts/truetype/fira-code/" in install
    check "woff" notin install
    check "share/firaCodeFonts" in rows[1].command

  test "useVariableFont off installs the static weights instead":
    let staticWeights = firaCodeInstallCommand(useVariableFont = false)
    check "cp $out/unpacked/ttf/*.ttf" in staticWeights
    check "variable_ttf" notin staticWeights
    check staticWeights.replace("/ttf/", "/variable_ttf/") ==
      firaCodeInstallCommand(useVariableFont = true)

  test "publishes one files artifact":
    let artifacts = registeredArtifacts("firaCodeSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "firaCodeFonts"
    check artifacts[0].kind == dakFiles
