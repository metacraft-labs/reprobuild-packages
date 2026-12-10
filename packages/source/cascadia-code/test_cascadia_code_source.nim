## Contract tests for the Cascadia Code source recipe: the pinned release
## asset, the tools its install runs, where it puts the fonts and the
## `variableFont` configurable.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

const
  TrueTypeDir = "$out/share/fonts/truetype/cascadia-code"
  OpenTypeDir = "$out/share/fonts/opentype/cascadia-code"

suite "cascadiaCodeSource source recipe":
  test "pins upstream's release asset and keeps the zip whole":
    let spec = registeredFetchSpec("cascadiaCodeSource")
    check spec.packageName == "cascadiaCodeSource"
    check spec.url == CascadiaCodeSourceUrl
    check spec.url == "https://github.com/microsoft/cascadia-code/releases/" &
      "download/v2407.24/CascadiaCode-2407.24.zip"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == CascadiaCodeSourceHash
    check spec.hashHex.len == 64
    # The tarball kind would run tar over a zip archive.
    check spec.kind == dfkDataFile

    let versions = registeredVersions("cascadiaCodeSource")
    check versions.len == 1
    check versions[0].version == CascadiaCodeVersion
    check versions[0].sourceRevision == "v2407.24"
    check versions[0].sourceUrl == CascadiaCodeSourceUrl
    check versions[0].sourceRepository == CascadiaCodeSourceRepository

  test "declares the tools the install runs and nothing else":
    check registeredAuthoredNativeBuildDeps("cascadiaCodeSource") ==
      @CascadiaCodeNativeBuildDeps
    check registeredBuildDeps("cascadiaCodeSource").len == 0
    check registeredRuntimeDeps("cascadiaCodeSource").len == 0

  test "the variableFont configurable is registered and off by default":
    check CascadiaCodeVariableFontConfigKey in registeredConfigKeys()
    check readConfigurable[bool](CascadiaCodeVariableFontConfigKey) == false
    check not variableFontRequested()

  test "the registered build installs the static instances of both formats":
    let rows = registeredShellActions("cascadiaCodeSource")
    var commands: seq[string]
    for row in rows:
      check row.packageName == "cascadiaCodeSource"
      check row.artifactName == "fonts"
      commands.add(row.command)
    check commands == cascadiaCodeInstallCommands()
    check commands == @[
      "rm -rf $out/share/fonts && mkdir -p " & TrueTypeDir & " " & OpenTypeDir,
      "unzip -q -o -j $extracted/source 'ttf/static/*.ttf' -d " & TrueTypeDir,
      "unzip -q -o -j $extracted/source 'otf/static/*.otf' -d " & OpenTypeDir,
      "chmod 0644 " & TrueTypeDir & "/* " & OpenTypeDir & "/*",
      "set -- " & TrueTypeDir & "/*.ttf; test \"$#\" -eq 72 && " &
        "test -f \"$1\" || { echo 'expected 72 ttf files in " &
        "share/fonts/truetype/cascadia-code' >&2; exit 1; }",
      "set -- " & OpenTypeDir & "/*.otf; test \"$#\" -eq 72 && " &
        "test -f \"$1\" || { echo 'expected 72 otf files in " &
        "share/fonts/opentype/cascadia-code' >&2; exit 1; }",
    ]

  test "variableFont installs the variable TrueType fonts alone":
    let commands = cascadiaCodeInstallCommands(variableFont = true)
    check commands == @[
      "rm -rf $out/share/fonts && mkdir -p " & TrueTypeDir,
      # `*` crosses directories in unzip's patterns, so the static
      # instances are excluded by name.
      "unzip -q -o -j $extracted/source 'ttf/*.ttf' -x 'ttf/static/*' -d " &
        TrueTypeDir,
      "chmod 0644 " & TrueTypeDir & "/*",
      "set -- " & TrueTypeDir & "/*.ttf; test \"$#\" -eq 12 && " &
        "test -f \"$1\" || { echo 'expected 12 ttf files in " &
        "share/fonts/truetype/cascadia-code' >&2; exit 1; }",
    ]
    for command in commands:
      check "opentype" notin command

  test "overriding the configurable selects the variable fonts":
    setConfigurable[bool](CascadiaCodeVariableFontConfigKey, true)
    try:
      check variableFontRequested()
      check cascadiaCodeInstallCommands(variableFontRequested()) ==
        cascadiaCodeInstallCommands(variableFont = true)
    finally:
      resetConfigurable(CascadiaCodeVariableFontConfigKey)
    check not variableFontRequested()

  test "publishes the fonts as one files collection":
    let artifacts = registeredArtifacts("cascadiaCodeSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "cascadiaCodeSource"
    check artifacts[0].artifactName == "fonts"
    check artifacts[0].kind == dakFiles
    check CascadiaCodeFamilies.len == 6
