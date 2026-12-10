## Contract test for the ``hackFontSource`` recipe: the pinned TrueType
## release tarball, its extraction shape and the place-only build. It reads
## the recipe's registrations, not a build output, so it runs from any
## working directory.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const ExpectedUrl =
  "https://github.com/source-foundry/Hack/releases/download/v3.003/Hack-v3.003-ttf.tar.xz"

suite "Hack source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("hackFontSource")
    check spec.packageName == "hackFontSource"
    check spec.url == ExpectedUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "d9ed5d0a07525c7e7bd587b4364e4bc41021dd668658d09864453d9bb374a78d"
    let versions = registeredVersions("hackFontSource")
    check versions.len == 1
    check versions[0].version == "3.003"
    check versions[0].sourceRevision == "v3.003"
    check versions[0].sourceRepository ==
      "https://github.com/source-foundry/Hack"

  test "the tarball is extracted by the fetch":
    let spec = registeredFetchSpec("hackFontSource")
    check spec.kind == dfkTarball
    # Members are `./Hack-*.ttf`: stripping one component leaves the files
    # at the top of the extracted tree.
    check spec.extractStrip == 1
    let deps = registeredNativeBuildDeps("hackFontSource")
    check "tar" in deps
    check "xz" in deps
    for dep in deps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check registeredBuildDeps("hackFontSource").len == 0
    check registeredRuntimeDeps("hackFontSource").len == 0

  test "places the TrueType files under share/fonts/truetype":
    let rows = registeredShellActions("hackFontSource")
    check rows.len == 2
    check rows[0].command == hackFontInstallCommand()
    check "cp $extracted/*.ttf $out/usr/share/fonts/truetype/hack/" in
      rows[0].command
    check "share/hackFonts" in rows[1].command

  test "publishes one files artifact":
    let artifacts = registeredArtifacts("hackFontSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "hackFonts"
    check artifacts[0].kind == dakFiles
