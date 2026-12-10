## Interface and graph-shape tests for the mandoc source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/mandoc/repro as mandocInterface

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc commandLines(): seq[string] =
  ## Every inline shell command the build emits, flattened to one string
  ## per action.
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.name == "argv":
        result.add(arg.encodedValues().join(" "))

suite "mandocSource source recipe":
  test "pins the upstream snapshot by its published digest":
    let spec = registeredFetchSpec("mandocSource")
    check spec.url == MandocSourceUrl
    check spec.url ==
      "https://mandoc.bsd.lv/snapshots/mandoc-1.14.6.tar.gz"
    check spec.hashHex == MandocSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("mandocSource")
    check versions.len == 1
    check versions[0].version == MandocVersion
    check versions[0].sourceUrl == MandocSourceUrl
    check versions[0].sourceRepository == MandocSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("mandocSource") ==
      @MandocNativeBuildDeps
    check registeredBuildDeps("mandocSource") == @MandocBuildDeps
    check registeredRuntimeDeps("mandocSource") == @MandocBuildDeps

  test "configures in the source tree through configure.local":
    resetBuildActionRegistry()
    buildMandocSourcePackage()
    let commands = commandLines()
    let configure = commands.filterIt("configure.local" in it)
    check configure.len == 1
    if configure.len == 1:
      # Each setting replaces a probe of the build host, or a default
      # that would land the install outside `/usr`.
      for line in MandocConfigureLocal:
        check line in configure[0]
      check "(cd src && ./configure)" in configure[0]
      # No argument reaches mandoc's configure, which takes none.
      check "./configure " notin configure[0]
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake", "cargo", "go"]
    check registeredBuildActions().anyIt(it.call.packageName == "make")

  test "publishes the formatter, not the man front ends":
    let artifacts = registeredArtifacts("mandocSource")
    check artifacts.mapIt(it.artifactName) == @["mandoc", "demandoc"]
    for artifact in artifacts:
      check artifact.packageName == "mandocSource"
      check artifact.kind == dakExecutable

suite "mandoc interface":
  test "realizes through the pinned nixpkgs at the same release":
    let hits = registeredPackages().filterIt(it.packageName == "mandoc")
    check hits.len == 1
    if hits.len == 1:
      check hits[0].nixProvisioning.len == 1
      check hits[0].nixProvisioning[0].selector == "nixpkgs#mandoc"
      check hits[0].nixProvisioning[0].executablePath == "bin/mandoc"
      # Upstream publishes no binaries.
      check hits[0].tarballProvisioning.len == 0
