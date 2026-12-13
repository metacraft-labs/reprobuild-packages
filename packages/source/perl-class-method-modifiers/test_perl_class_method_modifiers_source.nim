## Contract tests for the Class::Method::Modifiers distribution recipe: the pinned
## release, the declared dependencies and the module-tree steps.

import std/[strutils, unittest]

import repro_project_dsl

import ../perl_module_tree
import ./repro

suite "perlClassMethodModifiersSource source recipe":
  test "pins the 2.15 release from CPAN":
    let spec = registeredFetchSpec("perlClassMethodModifiersSource")
    check spec.url == PerlClassMethodModifiersSourceUrl
    check spec.url.endsWith("/Class-Method-Modifiers-" & PerlClassMethodModifiersVersion & ".tar.gz")
    check spec.hashHex == PerlClassMethodModifiersSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("perlClassMethodModifiersSource")
    check versions.len == 1
    check versions[0].version == PerlClassMethodModifiersVersion
    check versions[0].sourceRevision == "v" & PerlClassMethodModifiersVersion
    check versions[0].sourceUrl == PerlClassMethodModifiersSourceUrl
    check versions[0].sourceRepository == PerlClassMethodModifiersSourceRepository

  test "declares the copy tools and nothing outside Perl's core":
    check registeredAuthoredNativeBuildDeps("perlClassMethodModifiersSource") ==
      @PerlModuleTreeTools
    check registeredBuildDeps("perlClassMethodModifiersSource").len == 0
    check registeredRuntimeDeps("perlClassMethodModifiersSource").len == 0

  test "publishes the module tree under its command":
    let artifacts = registeredArtifacts("perlClassMethodModifiersSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "perl-class-method-modifiers"
    check artifacts[0].kind == dakExecutable

    resetDslPortShellStateForPackage("perlClassMethodModifiersSource")
    buildPerlClassMethodModifiersSourcePackage()
    var commands: seq[string] = @[]
    for action in registeredShellActions("perlClassMethodModifiersSource"):
      commands.add(action.command)
    check commands ==
      perlModuleTreeCommands("perl-class-method-modifiers", PerlClassMethodModifiersEntryModules)
