## Contract test for the ``jetbrainsMonoSource`` recipe.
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

suite "JetBrains Mono font recipe":

  test "pins upstream's release archive, fetched whole":
    let spec = registeredFetchSpec("jetbrainsMonoSource")
    check spec.packageName == "jetbrainsMonoSource"
    check spec.kind == dfkDataFile
    check spec.url == JetBrainsMonoArchiveUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == JetBrainsMonoArchiveSha256
    check spec.hashHex.len == 64

    let versions = registeredVersions("jetbrainsMonoSource")
    check versions.len == 1
    check versions[0].version == JetBrainsMonoVersion
    check versions[0].sourceRevision == "v2.304"
    check versions[0].sourceUrl == JetBrainsMonoArchiveUrl
    check versions[0].sourceRepository == "https://github.com/JetBrains/JetBrainsMono"

  test "declares the tools the install action runs":
    let native = registeredAuthoredNativeBuildDeps("jetbrainsMonoSource")
    check native.len > 0
    var hasPython = false
    for dep in native:
      if dep.startsWith("python3"):
        hasPython = true
    # ``python3 -m zipfile`` unpacks the archive; without it nothing is
    # installed.
    check hasPython
    check registeredBuildDeps("jetbrainsMonoSource").len == 0
    check registeredRuntimeDeps("jetbrainsMonoSource").len == 0

  test "declares one files artifact":
    let artifacts = registeredArtifacts("jetbrainsMonoSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "jetbrainsMonoSource"
    check artifacts[0].artifactName == "jetbrainsMonoFonts"
    check artifacts[0].kind == dakFiles
  test "the webfonts option defaults as Nixpkgs does":
    check readConfigurable[bool](JetBrainsMonoWebfontsConfigKey) == false
    check jetbrainsMonoWebfontsRequested() == false
  test "records the rendered install command as its only shell action":
    let rows = registeredShellActions("jetbrainsMonoSource")
    check rows.len == 1
    check rows[0].packageName == "jetbrainsMonoSource"
    check rows[0].artifactName == "jetbrainsMonoFonts"
    check rows[0].command == jetbrainsMonoInstallCommand()

  test "unpacks the archive and installs the fonts under usr/share/fonts":
    let command = jetbrainsMonoInstallCommand()
    check command.startsWith("set -eu && rm -rf unpacked && python3 -m zipfile -e source unpacked")
    check "unpacked/fonts/ttf/*.ttf" in command
    check "unpacked/fonts/variable/*.ttf" in command
    check "$out/usr/share/fonts/truetype/jetbrains-mono/" in command
    check "cp unpacked/OFL.txt $out/usr/share/licenses/jetbrains-mono/" in command
    check command.endsWith("> $out/share/jetbrainsMonoFonts")

  test "the webfonts option selects the installed files":
    let on = jetbrainsMonoInstallCommand(webfonts = true)
    let off = jetbrainsMonoInstallCommand(webfonts = false)
    check "unpacked/fonts/webfonts/*.woff2" in on
    check "unpacked/fonts/webfonts/*.woff2" notin off
    check "$out/usr/share/fonts/woff2/jetbrains-mono/" in on
    check "$out/usr/share/fonts/woff2/jetbrains-mono/" notin off
    check jetbrainsMonoInstallCommand() == jetbrainsMonoInstallCommand(webfonts = false)
