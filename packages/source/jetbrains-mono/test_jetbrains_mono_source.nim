## Contract test for the ``jetbrainsMonoSource`` recipe: the pinned release
## archive, the fetch kind that keeps a zip whole, the unpack-and-place build
## and the ``webfonts`` option. It reads the recipe's registrations, not a
## build output, so it runs from any working directory.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const ExpectedUrl =
  "https://github.com/JetBrains/JetBrainsMono/releases/download/v2.304/JetBrainsMono-2.304.zip"

suite "JetBrains Mono source recipe":
  test "pins the upstream release archive":
    let spec = registeredFetchSpec("jetbrainsMonoSource")
    check spec.packageName == "jetbrainsMonoSource"
    check spec.url == ExpectedUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "6f6376c6ed2960ea8a963cd7387ec9d76e3f629125bc33d1fdcd7eb7012f7bbf"
    let versions = registeredVersions("jetbrainsMonoSource")
    check versions.len == 1
    check versions[0].version == "2.304"
    check versions[0].sourceRevision == "v2.304"
    check versions[0].sourceRepository ==
      "https://github.com/JetBrains/JetBrainsMono"

  test "the zip is fetched whole, not run through tar":
    check registeredFetchSpec("jetbrainsMonoSource").kind == dfkDataFile

  test "unpacking needs an interpreter and no compiler":
    let deps = registeredNativeBuildDeps("jetbrainsMonoSource")
    var interpreters = 0
    for dep in deps:
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    check registeredBuildDeps("jetbrainsMonoSource").len == 0
    check registeredRuntimeDeps("jetbrainsMonoSource").len == 0

  test "places static and variable TrueType files, web fonts off":
    let rows = registeredShellActions("jetbrainsMonoSource")
    check rows.len == 2
    check rows[0].command == jetbrainsMonoInstallCommand(webfonts = false)
    let install = rows[0].command
    check "python3 -m zipfile -e $extracted/source" in install
    check "fonts/ttf/*.ttf" in install
    check "fonts/variable/*.ttf" in install
    check "$out/usr/share/fonts/truetype/jetbrains-mono/" in install
    check "woff2" notin install
    check "share/jetbrainsMonoFonts" in rows[1].command

  test "the webfonts option adds the WOFF2 files and nothing else":
    let plain = jetbrainsMonoInstallCommand(webfonts = false)
    let web = jetbrainsMonoInstallCommand(webfonts = true)
    check "fonts/webfonts/*.woff2" in web
    check "$out/usr/share/fonts/woff2/jetbrains-mono/" in web
    # The extra step sits before the cleanup; the rest is unchanged.
    check web.replace(" && mkdir -p $out/usr/share/fonts/woff2/jetbrains-mono" &
      " && cp $out/unpacked/fonts/webfonts/*.woff2" &
      " $out/usr/share/fonts/woff2/jetbrains-mono/", "") == plain

  test "publishes one files artifact":
    let artifacts = registeredArtifacts("jetbrainsMonoSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "jetbrainsMonoFonts"
    check artifacts[0].kind == dakFiles
