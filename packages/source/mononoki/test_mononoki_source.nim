## Contract tests for the mononoki source recipe: the pinned release asset,
## the tools its install runs and where it puts the fonts.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

suite "mononokiSource source recipe":
  test "pins upstream's release asset and keeps the zip whole":
    let spec = registeredFetchSpec("mononokiSource")
    check spec.packageName == "mononokiSource"
    check spec.url == MononokiSourceUrl
    check spec.url ==
      "https://github.com/madmalik/mononoki/releases/download/1.6/mononoki.zip"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == MononokiSourceHash
    check spec.hashHex.len == 64
    # The tarball kind would run tar over a zip archive.
    check spec.kind == dfkDataFile

    let versions = registeredVersions("mononokiSource")
    check versions.len == 1
    check versions[0].version == MononokiVersion
    check versions[0].sourceRevision == MononokiVersion
    check versions[0].sourceUrl == MononokiSourceUrl
    check versions[0].sourceRepository == MononokiSourceRepository

  test "declares the tools the install runs and nothing else":
    check registeredAuthoredNativeBuildDeps("mononokiSource") ==
      @MononokiNativeBuildDeps
    check registeredBuildDeps("mononokiSource").len == 0
    check registeredRuntimeDeps("mononokiSource").len == 0
    # nixpkgs takes no override arguments for it; neither does this recipe.
    for key in registeredConfigKeys():
      check not key.startsWith("package.mononokiSource.")

  test "installs each format into the package's own font directory":
    let rows = registeredShellActions("mononokiSource")
    check rows.len == 6
    for row in rows:
      check row.packageName == "mononokiSource"
      check row.artifactName == "fonts"
    check rows[0].command == "rm -rf $out/share/fonts && mkdir -p " &
      "$out/share/fonts/truetype/mononoki $out/share/fonts/opentype/mononoki"
    check rows[1].command == "unzip -q -o -j $extracted/source '*.ttf' " &
      "-d $out/share/fonts/truetype/mononoki"
    check rows[2].command == "unzip -q -o -j $extracted/source '*.otf' " &
      "-d $out/share/fonts/opentype/mononoki"
    check rows[3].command == "chmod 0644 " &
      "$out/share/fonts/truetype/mononoki/* $out/share/fonts/opentype/mononoki/*"
    # Each format must arrive complete: the four faces, not a pattern that
    # matched nothing.
    check rows[4].command ==
      "set -- $out/share/fonts/truetype/mononoki/*.ttf; test \"$#\" -eq 4 " &
      "&& test -f \"$1\" || { echo 'expected 4 ttf files in " &
      "share/fonts/truetype/mononoki' >&2; exit 1; }"
    check rows[5].command ==
      "set -- $out/share/fonts/opentype/mononoki/*.otf; test \"$#\" -eq 4 " &
      "&& test -f \"$1\" || { echo 'expected 4 otf files in " &
      "share/fonts/opentype/mononoki' >&2; exit 1; }"

  test "publishes the fonts as one files collection":
    let artifacts = registeredArtifacts("mononokiSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "mononokiSource"
    check artifacts[0].artifactName == "fonts"
    check artifacts[0].kind == dakFiles
    check MononokiFamilies == ["mononoki"]
