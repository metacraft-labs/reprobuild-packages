## Interface and build-step tests for the git-quick-stats source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("gitQuickStatsSource")
  buildGitQuickStatsSourcePackage()
  registeredShellActions("gitQuickStatsSource").mapIt(it.command)

suite "gitQuickStatsSource source recipe":
  test "pins the upstream 2.11.0 tag archive":
    let spec = registeredFetchSpec("gitQuickStatsSource")
    # The project moved from arzzen/git-quick-stats to its own organisation;
    # the archive comes from the current home.
    check spec.url ==
      "https://github.com/git-quick-stats/git-quick-stats/archive/refs/tags/2.11.0.tar.gz"
    check spec.hashHex ==
      "7f522e604849a1c645d1379bca8e69d14382df3f1a29cb4a7cf1421c514f5562"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("gitQuickStatsSource")
    check versions.len == 1
    check versions[0].version == GitQuickStatsVersion
    check versions[0].sourceRevision == GitQuickStatsVersion
    check versions[0].sourceRepository == GitQuickStatsSourceRepository

  test "declares the install's tools and what the script runs with":
    check registeredAuthoredNativeBuildDeps("gitQuickStatsSource") ==
      @GitQuickStatsNativeBuildDeps
    check "sh" in GitQuickStatsNativeBuildDeps
    # The shell is passed to make, so `which` is not needed.
    check "which" notin GitQuickStatsNativeBuildDeps
    check registeredRuntimeDeps("gitQuickStatsSource") ==
      @GitQuickStatsRuntimeDeps

  test "runs upstream's install on a scratch copy with an explicit shell":
    let commands = buildCommands()
    let install = commands.filterIt("make " in it and " install" in it)
    check install.len == 1
    check install[0].startsWith("cd " & GitQuickStatsScratch & "/src && ")
    check "SHELL=\"$(command -v bash)\"" in install[0]
    check "PREFIX=$out" in install[0]
    check "reinstall" notin install[0]
    check commands.anyIt("cp -a $extracted/. " & GitQuickStatsScratch & "/src/" in it)
    check commands.allIt("cd $extracted" notin it)
    check commands.anyIt(it == "rm -rf " & GitQuickStatsScratch)

  test "the build checks the installed script and man page":
    let commands = buildCommands()
    check commands.anyIt("bash -n $out/bin/git-quick-stats" in it and
      "$out/share/man/man1/git-quick-stats.1" in it)

  test "publishes the git-quick-stats command":
    let artifacts = registeredArtifacts("gitQuickStatsSource")
    check artifacts.mapIt(it.artifactName) == @["git-quick-stats"]
    check artifacts[0].kind == dakExecutable
