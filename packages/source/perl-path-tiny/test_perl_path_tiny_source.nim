## Contract tests for the Path::Tiny distribution recipe: the pinned
## release, the declared dependencies and the module-tree steps.

import std/[strutils, unittest]

import repro_project_dsl

import ../perl_module_tree
import ./repro

suite "perlPathTinySource source recipe":
  test "pins the 0.150 release from CPAN":
    let spec = registeredFetchSpec("perlPathTinySource")
    check spec.url == PerlPathTinySourceUrl
    check spec.url.endsWith("/Path-Tiny-" & PerlPathTinyVersion & ".tar.gz")
    check spec.hashHex == PerlPathTinySourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("perlPathTinySource")
    check versions.len == 1
    check versions[0].version == PerlPathTinyVersion
    check versions[0].sourceRevision == "release-" & PerlPathTinyVersion
    check versions[0].sourceUrl == PerlPathTinySourceUrl
    check versions[0].sourceRepository == PerlPathTinySourceRepository

  test "declares the copy tools and nothing outside Perl's core":
    check registeredAuthoredNativeBuildDeps("perlPathTinySource") ==
      @PerlModuleTreeTools
    check registeredBuildDeps("perlPathTinySource").len == 0
    check registeredRuntimeDeps("perlPathTinySource").len == 0

  test "publishes the module tree under its command":
    let artifacts = registeredArtifacts("perlPathTinySource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "perl-path-tiny"
    check artifacts[0].kind == dakExecutable

    resetDslPortShellStateForPackage("perlPathTinySource")
    buildPerlPathTinySourcePackage()
    var commands: seq[string] = @[]
    for action in registeredShellActions("perlPathTinySource"):
      commands.add(action.command)
    check commands ==
      perlModuleTreeCommands("perl-path-tiny", PerlPathTinyEntryModules)
