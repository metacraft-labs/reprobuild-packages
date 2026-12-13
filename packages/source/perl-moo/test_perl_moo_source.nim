## Contract tests for the Moo distribution recipe: the pinned release, the
## declared dependencies and the module-tree steps.

import std/[strutils, unittest]

import repro_project_dsl

import ../perl_module_tree
import ./repro

suite "perlMooSource source recipe":
  test "pins the 2.005005 release from CPAN":
    let spec = registeredFetchSpec("perlMooSource")
    check spec.url == PerlMooSourceUrl
    check spec.url.endsWith("/Moo-" & PerlMooVersion & ".tar.gz")
    check spec.hashHex == PerlMooSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("perlMooSource")
    check versions.len == 1
    check versions[0].version == PerlMooVersion
    check versions[0].sourceRevision == "v" & PerlMooVersion
    check versions[0].sourceUrl == PerlMooSourceUrl
    check versions[0].sourceRepository == PerlMooSourceRepository

  test "declares the copy tools and Moo's run-time distributions":
    check registeredAuthoredNativeBuildDeps("perlMooSource") ==
      @PerlModuleTreeTools
    check registeredBuildDeps("perlMooSource").len == 0
    check registeredRuntimeDeps("perlMooSource") == @PerlMooRuntimeDeps

  test "publishes the module tree under its command":
    let artifacts = registeredArtifacts("perlMooSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "perl-moo"
    check artifacts[0].kind == dakExecutable

    resetDslPortShellStateForPackage("perlMooSource")
    buildPerlMooSourcePackage()
    var commands: seq[string] = @[]
    for action in registeredShellActions("perlMooSource"):
      commands.add(action.command)
    check commands == perlModuleTreeCommands("perl-moo", PerlMooEntryModules)
