## Contract tests for the AppConfig distribution recipe: the pinned
## release, the declared dependencies and the module-tree steps.

import std/[strutils, unittest]

import repro_project_dsl

import ../perl_module_tree
import ./repro

suite "perlAppConfigSource source recipe":
  test "pins the 1.71 release from CPAN":
    let spec = registeredFetchSpec("perlAppConfigSource")
    check spec.url == PerlAppConfigSourceUrl
    check spec.url.endsWith("/AppConfig-" & PerlAppConfigVersion & ".tar.gz")
    check spec.hashHex == PerlAppConfigSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("perlAppConfigSource")
    check versions.len == 1
    check versions[0].version == PerlAppConfigVersion
    check versions[0].sourceRevision == PerlAppConfigVersion
    check versions[0].sourceUrl == PerlAppConfigSourceUrl
    check versions[0].sourceRepository == PerlAppConfigSourceRepository

  test "declares the copy tools and nothing outside Perl's core":
    check registeredAuthoredNativeBuildDeps("perlAppConfigSource") ==
      @PerlModuleTreeTools
    check registeredBuildDeps("perlAppConfigSource").len == 0
    check registeredRuntimeDeps("perlAppConfigSource").len == 0

  test "publishes the module tree under its command":
    let artifacts = registeredArtifacts("perlAppConfigSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "perl-appconfig"
    check artifacts[0].kind == dakExecutable

    resetDslPortShellStateForPackage("perlAppConfigSource")
    buildPerlAppConfigSourcePackage()
    var commands: seq[string] = @[]
    for action in registeredShellActions("perlAppConfigSource"):
      commands.add(action.command)
    check commands ==
      perlModuleTreeCommands("perl-appconfig", PerlAppConfigEntryModules)
