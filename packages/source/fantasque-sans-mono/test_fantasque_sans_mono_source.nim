## Contract tests for the Fantasque Sans Mono source recipe: the pinned
## release asset, the tools its install runs and where it puts the fonts.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

const
  TrueTypeDir = "$out/share/fonts/truetype/fantasque-sans-mono"
  OpenTypeDir = "$out/share/fonts/opentype/fantasque-sans-mono"
  DocDir = "$out/share/doc/fantasque-sans-mono"

suite "fantasqueSansMonoSource source recipe":
  test "pins upstream's release asset and keeps the zip whole":
    let spec = registeredFetchSpec("fantasqueSansMonoSource")
    check spec.packageName == "fantasqueSansMonoSource"
    check spec.url == FantasqueSansMonoSourceUrl
    check spec.url == "https://github.com/belluzj/fantasque-sans/releases/" &
      "download/v1.8.0/FantasqueSansMono-Normal.zip"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == FantasqueSansMonoSourceHash
    check spec.hashHex.len == 64
    # The tarball kind would run tar over a zip archive.
    check spec.kind == dfkDataFile

    let versions = registeredVersions("fantasqueSansMonoSource")
    check versions.len == 1
    check versions[0].version == FantasqueSansMonoVersion
    check versions[0].sourceRevision == "v1.8.0"
    check versions[0].sourceUrl == FantasqueSansMonoSourceUrl
    check versions[0].sourceRepository == FantasqueSansMonoSourceRepository

  test "declares the tools the install runs and nothing else":
    check registeredAuthoredNativeBuildDeps("fantasqueSansMonoSource") ==
      @FantasqueSansMonoNativeBuildDeps
    check registeredBuildDeps("fantasqueSansMonoSource").len == 0
    check registeredRuntimeDeps("fantasqueSansMonoSource").len == 0
    # nixpkgs takes no override arguments for it; neither does this recipe.
    for key in registeredConfigKeys():
      check not key.startsWith("package.fantasqueSansMonoSource.")

  test "installs each format into the package's own font directory":
    let rows = registeredShellActions("fantasqueSansMonoSource")
    var commands: seq[string]
    for row in rows:
      check row.packageName == "fantasqueSansMonoSource"
      check row.artifactName == "fonts"
      commands.add(row.command)
    check commands == @[
      "rm -rf $out/share/fonts " & DocDir & " && mkdir -p " & TrueTypeDir &
        " " & OpenTypeDir & " " & DocDir,
      "unzip -q -o -j $extracted/source 'TTF/*.ttf' -d " & TrueTypeDir,
      "unzip -q -o -j $extracted/source 'OTF/*.otf' -d " & OpenTypeDir,
      # nixpkgs' `doc` output: the archive's `*.md` and `*.txt` files.
      "unzip -q -o -j $extracted/source README.md CHANGELOG.md LICENSE.txt " &
        "-d " & DocDir,
      "chmod 0644 " & TrueTypeDir & "/* " & OpenTypeDir & "/* " & DocDir & "/*",
      "set -- " & TrueTypeDir & "/*.ttf; test \"$#\" -eq 4 && " &
        "test -f \"$1\" || { echo 'expected 4 ttf files in " &
        "share/fonts/truetype/fantasque-sans-mono' >&2; exit 1; }",
      "set -- " & OpenTypeDir & "/*.otf; test \"$#\" -eq 4 && " &
        "test -f \"$1\" || { echo 'expected 4 otf files in " &
        "share/fonts/opentype/fantasque-sans-mono' >&2; exit 1; }",
    ]
    # The web fonts stay out, as they stay out of nixpkgs' default output.
    for command in commands:
      check "Webfonts" notin command

  test "publishes the fonts as one files collection":
    let artifacts = registeredArtifacts("fantasqueSansMonoSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "fantasqueSansMonoSource"
    check artifacts[0].artifactName == "fonts"
    check artifacts[0].kind == dakFiles
    check FantasqueSansMonoFamilies == ["Fantasque Sans Mono"]
