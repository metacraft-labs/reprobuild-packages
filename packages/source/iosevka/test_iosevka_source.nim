## Contract tests for the Iosevka source recipe: the pinned prebuilt release
## asset, the tools its install runs and where it puts the fonts.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

const TrueTypeDir = "$out/share/fonts/truetype/iosevka"

suite "iosevkaSource source recipe":
  test "pins upstream's TrueType-collection asset and keeps the zip whole":
    let spec = registeredFetchSpec("iosevkaSource")
    check spec.packageName == "iosevkaSource"
    check spec.url == IosevkaSourceUrl
    check spec.url == "https://github.com/be5invis/Iosevka/releases/" &
      "download/v34.9.2/PkgTTC-Iosevka-34.9.2.zip"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == IosevkaSourceHash
    check spec.hashHex.len == 64
    # The tarball kind would run tar over a zip archive.
    check spec.kind == dfkDataFile
    # The digest is the one upstream publishes beside the asset.
    check IosevkaChecksumsUrl == "https://github.com/be5invis/Iosevka/" &
      "releases/download/v34.9.2/SHA-256.txt"

    let versions = registeredVersions("iosevkaSource")
    check versions.len == 1
    check versions[0].version == IosevkaVersion
    check versions[0].sourceRevision == "v34.9.2"
    check versions[0].sourceUrl == IosevkaSourceUrl
    check versions[0].sourceRepository == IosevkaSourceRepository

  test "installs prebuilt fonts: no Node toolchain, only the unpacking tools":
    check registeredAuthoredNativeBuildDeps("iosevkaSource") ==
      @IosevkaNativeBuildDeps
    for dep in registeredNativeBuildDeps("iosevkaSource"):
      check not dep.startsWith("node")
      check not dep.startsWith("npm")
      check not dep.startsWith("ttfautohint")
    check registeredBuildDeps("iosevkaSource").len == 0
    check registeredRuntimeDeps("iosevkaSource").len == 0
    for key in registeredConfigKeys():
      check not key.startsWith("package.iosevkaSource.")

  test "installs the collections into the package's font directory":
    let rows = registeredShellActions("iosevkaSource")
    var commands: seq[string]
    for row in rows:
      check row.packageName == "iosevkaSource"
      check row.artifactName == "fonts"
      commands.add(row.command)
    check commands == @[
      "rm -rf $out/share/fonts && mkdir -p " & TrueTypeDir,
      "unzip -q -o -j $extracted/source '*.ttc' -d " & TrueTypeDir,
      "chmod 0644 " & TrueTypeDir & "/*",
      "set -- " & TrueTypeDir & "/*.ttc; test \"$#\" -eq 9 && " &
        "test -f \"$1\" || { echo 'expected 9 ttc files in " &
        "share/fonts/truetype/iosevka' >&2; exit 1; }",
    ]
    # Collections only: no separate TrueType files.
    for command in commands:
      check "*.ttf" notin command

  test "publishes the fonts as one files collection":
    let artifacts = registeredArtifacts("iosevkaSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "iosevkaSource"
    check artifacts[0].artifactName == "fonts"
    check artifacts[0].kind == dakFiles
    check IosevkaFamilies == ["Iosevka", "Iosevka Term", "Iosevka Fixed"]
