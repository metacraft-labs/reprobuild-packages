## Contract tests for the Monaspace source recipe: the pinned release asset,
## the tools its install runs and where it puts the fonts.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

const OpenTypeDir = "$out/share/fonts/opentype/monaspace"

suite "monaspaceSource source recipe":
  test "pins upstream's static-instance asset and keeps the zip whole":
    let spec = registeredFetchSpec("monaspaceSource")
    check spec.packageName == "monaspaceSource"
    check spec.url == MonaspaceSourceUrl
    check spec.url == "https://github.com/githubnext/monaspace/releases/" &
      "download/v1.400/monaspace-static-v1.400.zip"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == MonaspaceSourceHash
    check spec.hashHex.len == 64
    # The tarball kind would run tar over a zip archive.
    check spec.kind == dfkDataFile

    let versions = registeredVersions("monaspaceSource")
    check versions.len == 1
    check versions[0].version == MonaspaceVersion
    check versions[0].sourceRevision == "v1.400"
    check versions[0].sourceUrl == MonaspaceSourceUrl
    check versions[0].sourceRepository == MonaspaceSourceRepository

  test "declares the tools the install runs and nothing else":
    check registeredAuthoredNativeBuildDeps("monaspaceSource") ==
      @MonaspaceNativeBuildDeps
    check registeredBuildDeps("monaspaceSource").len == 0
    check registeredRuntimeDeps("monaspaceSource").len == 0
    # nixpkgs takes no override arguments for it; neither does this recipe.
    for key in registeredConfigKeys():
      check not key.startsWith("package.monaspaceSource.")

  test "installs the static instances into the package's font directory":
    let rows = registeredShellActions("monaspaceSource")
    var commands: seq[string]
    for row in rows:
      check row.packageName == "monaspaceSource"
      check row.artifactName == "fonts"
      commands.add(row.command)
    check commands == @[
      "rm -rf $out/share/fonts && mkdir -p " & OpenTypeDir,
      # `-j` drops the archive's per-family directories.
      "unzip -q -o -j $extracted/source '*.otf' -d " & OpenTypeDir,
      "chmod 0644 " & OpenTypeDir & "/*",
      "set -- " & OpenTypeDir & "/*.otf; test \"$#\" -eq 210 && " &
        "test -f \"$1\" || { echo 'expected 210 otf files in " &
        "share/fonts/opentype/monaspace' >&2; exit 1; }",
    ]

  test "publishes the fonts as one files collection":
    let artifacts = registeredArtifacts("monaspaceSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "monaspaceSource"
    check artifacts[0].artifactName == "fonts"
    check artifacts[0].kind == dakFiles
    check MonaspaceFamilies.len == 5
    for family in MonaspaceFamilies:
      check family.startsWith("Monaspace ")
