## Contract test for the `liquidpromptSource` recipe: the release pin, the
## declared tools and the installed layout. It does not replace a real
## build.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc installCommands(): seq[string] =
  resetDslPortShellStateForPackage("liquidpromptSource")
  buildLiquidpromptSourcePackage()
  registeredShellActions("liquidpromptSource").mapIt(it.command)

suite "liquidpromptSource source recipe":
  test "pins upstream's release tarball":
    let spec = registeredFetchSpec("liquidpromptSource")
    check spec.packageName == "liquidpromptSource"
    check spec.kind == dfkTarball
    check spec.url == LiquidpromptSourceUrl
    check spec.url == "https://github.com/liquidprompt/liquidprompt/" &
      "releases/download/v2.3.0/liquidprompt-v2.3.0.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == LiquidpromptSourceHash
    check spec.hashHex ==
      "ff274d36f47f4fb6a34c6eb1eae2d58e51944a863b74031ff29c6c03ab011ec3"
    check spec.extractStrip == 1

    let versions = registeredVersions("liquidpromptSource")
    check versions.len == 1
    check versions[0].version == LiquidpromptVersion
    check versions[0].sourceRevision == "v2.3.0"
    check versions[0].sourceRepository == LiquidpromptSourceRepository

  test "copies files with shell tools only":
    check registeredAuthoredNativeBuildDeps("liquidpromptSource") ==
      @["sh", "mkdir", "cp", "rm", "chmod"]
    check registeredBuildDeps("liquidpromptSource").len == 0

  test "puts the sourced script on PATH":
    let artifacts = registeredArtifacts("liquidpromptSource")
    check artifacts.mapIt(it.artifactName) == @["liquidprompt"]
    check artifacts[0].kind == dakExecutable
    let commands = installCommands()
    check commands.anyIt(
      "cp $extracted/liquidprompt $out/bin/liquidprompt" in it)

  test "installs the zsh plugin, themes, presets, rc template and man pages":
    let commands = installCommands().join("\n")
    check "liquidprompt.plugin.zsh $out/share/zsh/plugins/liquidprompt/" in
      commands
    check "cp -R $extracted/themes $out/share/liquidprompt/themes" in commands
    check "$extracted/contrib/presets $out/share/liquidprompt/contrib/presets" in
      commands
    check "$extracted/liquidpromptrc-dist $out/share/doc/liquidprompt/" in
      commands
    for section in ["3", "5", "7"]:
      check ("liquidprompt." & section & " $out/share/man/man" & section) in
        commands

  test "never writes into the extracted source":
    for command in installCommands():
      check "cd $extracted" notin command
      check "> $extracted" notin command
