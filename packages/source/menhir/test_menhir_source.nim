## Interface and build-step tests for the menhir source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "menhirSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("menhirSource")
    check spec.url == MenhirSourceUrl
    check spec.url.startsWith(MenhirSourceRepository & "/-/archive/" &
      MenhirVersion & "/")
    check spec.hashHex == MenhirSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("menhirSource")
    check versions.len == 1
    check versions[0].version == MenhirVersion
    check versions[0].sourceRevision == MenhirVersion
    check versions[0].sourceUrl == MenhirSourceUrl
    check versions[0].sourceRepository == MenhirSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("menhirSource") ==
      @MenhirNativeBuildDeps
    check registeredBuildDeps("menhirSource").len == 0
    check registeredRuntimeDeps("menhirSource").len == 0

  test "builds and installs every package of the tag out of the source tree":
    resetDslPortShellStateForPackage("menhirSource")
    buildMenhirSourcePackage()
    let commands = registeredShellActions("menhirSource").mapIt(it.command)
    check commands.len == 4
    check commands[0].startsWith("dune build ")
    check "-p " & MenhirDunePackages.join(",") in commands[0]
    check commands[1].startsWith("dune install ")
    check commands[1].endsWith(MenhirDunePackages.join(" "))
    check "--prefix $out" in commands[1]
    for command in commands[0 .. 1]:
      check "--build-dir $out/" in command
    check commands.allIt("coq-menhirlib" notin it)
    check commands[3] == "$out/bin/menhir --version"

  test "publishes the menhir executable":
    let artifacts = registeredArtifacts("menhirSource")
    check artifacts.mapIt(it.artifactName) == @["menhir"]
    check artifacts[0].packageName == "menhirSource"
    check artifacts[0].kind == dakExecutable
