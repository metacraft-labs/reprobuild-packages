## Contract tests for the Sub::Quote and Sub::Defer distribution recipe: the pinned
## release, the declared dependencies and the module-tree steps.

import std/[strutils, unittest]

import repro_project_dsl

import ../perl_module_tree
import ./repro

suite "perlSubQuoteSource source recipe":
  test "pins the 2.006009 release from CPAN":
    let spec = registeredFetchSpec("perlSubQuoteSource")
    check spec.url == PerlSubQuoteSourceUrl
    check spec.url.endsWith("/Sub-Quote-" & PerlSubQuoteVersion & ".tar.gz")
    check spec.hashHex == PerlSubQuoteSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("perlSubQuoteSource")
    check versions.len == 1
    check versions[0].version == PerlSubQuoteVersion
    check versions[0].sourceRevision == "v" & PerlSubQuoteVersion
    check versions[0].sourceUrl == PerlSubQuoteSourceUrl
    check versions[0].sourceRepository == PerlSubQuoteSourceRepository

  test "declares the copy tools and nothing outside Perl's core":
    check registeredAuthoredNativeBuildDeps("perlSubQuoteSource") ==
      @PerlModuleTreeTools
    check registeredBuildDeps("perlSubQuoteSource").len == 0
    check registeredRuntimeDeps("perlSubQuoteSource").len == 0

  test "publishes the module tree under its command":
    let artifacts = registeredArtifacts("perlSubQuoteSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "perl-sub-quote"
    check artifacts[0].kind == dakExecutable

    resetDslPortShellStateForPackage("perlSubQuoteSource")
    buildPerlSubQuoteSourcePackage()
    var commands: seq[string] = @[]
    for action in registeredShellActions("perlSubQuoteSource"):
      commands.add(action.command)
    check commands ==
      perlModuleTreeCommands("perl-sub-quote", PerlSubQuoteEntryModules)
