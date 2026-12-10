## Contract tests for the Victor Mono source recipe: the pinned archive, the
## tools its install runs and where it puts the fonts.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

const
  TrueTypeDir = "$out/share/fonts/truetype/victor-mono"
  OpenTypeDir = "$out/share/fonts/opentype/victor-mono"
  DocDir = "$out/share/doc/victor-mono"

suite "victorMonoSource source recipe":
  test "pins the archive at the release tag and keeps the zip whole":
    let spec = registeredFetchSpec("victorMonoSource")
    check spec.packageName == "victorMonoSource"
    check spec.url == VictorMonoSourceUrl
    check spec.url == "https://raw.githubusercontent.com/rubjo/victor-mono/" &
      "v1.5.6/public/VictorMonoAll.zip"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == VictorMonoSourceHash
    check spec.hashHex.len == 64
    # The tarball kind would run tar over a zip archive.
    check spec.kind == dfkDataFile

    let versions = registeredVersions("victorMonoSource")
    check versions.len == 1
    check versions[0].version == VictorMonoVersion
    check versions[0].sourceRevision == "v1.5.6"
    check versions[0].sourceUrl == VictorMonoSourceUrl
    check versions[0].sourceRepository == VictorMonoSourceRepository

  test "declares the tools the install runs and nothing else":
    check registeredAuthoredNativeBuildDeps("victorMonoSource") ==
      @VictorMonoNativeBuildDeps
    check registeredBuildDeps("victorMonoSource").len == 0
    check registeredRuntimeDeps("victorMonoSource").len == 0
    # nixpkgs takes no override arguments for it; neither does this recipe.
    for key in registeredConfigKeys():
      check not key.startsWith("package.victorMonoSource.")

  test "installs each format into the package's own font directory":
    let rows = registeredShellActions("victorMonoSource")
    var commands: seq[string]
    for row in rows:
      check row.packageName == "victorMonoSource"
      check row.artifactName == "fonts"
      commands.add(row.command)
    check commands == @[
      "rm -rf $out/share/fonts " & DocDir & " && mkdir -p " & TrueTypeDir &
        " " & OpenTypeDir & " " & DocDir,
      "unzip -q -o -j $extracted/source 'TTF/*.ttf' -d " & TrueTypeDir,
      "unzip -q -o -j $extracted/source 'OTF/*.otf' -d " & OpenTypeDir,
      "unzip -q -o -j $extracted/source LICENSE.txt -d " & DocDir,
      "chmod 0644 " & TrueTypeDir & "/* " & OpenTypeDir & "/* " & DocDir & "/*",
      "set -- " & TrueTypeDir & "/*.ttf; test \"$#\" -eq 21 && " &
        "test -f \"$1\" || { echo 'expected 21 ttf files in " &
        "share/fonts/truetype/victor-mono' >&2; exit 1; }",
      "set -- " & OpenTypeDir & "/*.otf; test \"$#\" -eq 21 && " &
        "test -f \"$1\" || { echo 'expected 21 otf files in " &
        "share/fonts/opentype/victor-mono' >&2; exit 1; }",
    ]
    # The web fonts stay out, as they stay out of nixpkgs' default output.
    for command in commands:
      check "WOFF" notin command
      check "EOT" notin command

  test "publishes the fonts as one files collection":
    let artifacts = registeredArtifacts("victorMonoSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "victorMonoSource"
    check artifacts[0].artifactName == "fonts"
    check artifacts[0].kind == dakFiles
    check VictorMonoFamilies == ["Victor Mono"]
