## Contract tests for the Role::Tiny distribution recipe: the pinned
## release, the declared dependencies and the module-tree steps.

import std/[strutils, unittest]

import repro_project_dsl

import ../perl_module_tree
import ./repro

suite "perlRoleTinySource source recipe":
  test "pins the 2.002005 release from CPAN":
    let spec = registeredFetchSpec("perlRoleTinySource")
    check spec.url == PerlRoleTinySourceUrl
    check spec.url.endsWith("/Role-Tiny-" & PerlRoleTinyVersion & ".tar.gz")
    check spec.hashHex == PerlRoleTinySourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("perlRoleTinySource")
    check versions.len == 1
    check versions[0].version == PerlRoleTinyVersion
    check versions[0].sourceRevision == "v" & PerlRoleTinyVersion
    check versions[0].sourceUrl == PerlRoleTinySourceUrl
    check versions[0].sourceRepository == PerlRoleTinySourceRepository

  test "declares the copy tools and nothing outside Perl's core":
    check registeredAuthoredNativeBuildDeps("perlRoleTinySource") ==
      @PerlModuleTreeTools
    check registeredBuildDeps("perlRoleTinySource").len == 0
    check registeredRuntimeDeps("perlRoleTinySource").len == 0

  test "publishes the module tree under its command":
    let artifacts = registeredArtifacts("perlRoleTinySource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "perl-role-tiny"
    check artifacts[0].kind == dakExecutable

    resetDslPortShellStateForPackage("perlRoleTinySource")
    buildPerlRoleTinySourcePackage()
    var commands: seq[string] = @[]
    for action in registeredShellActions("perlRoleTinySource"):
      commands.add(action.command)
    check commands ==
      perlModuleTreeCommands("perl-role-tiny", PerlRoleTinyEntryModules)
