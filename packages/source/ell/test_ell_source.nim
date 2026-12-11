## Interface and graph-shape tests for the ell source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc configureScript(): string =
  ## The `sh -c` body of the out-of-tree configure action.
  for action in registeredBuildActions():
    for argument in action.call.arguments:
      if argument.name == "argv" and "/configure " in argument.encodedValue:
        return argument.encodedValue.split('\x1f')[^1]
  raise newException(ValueError, "configure action not found")

suite "ellSource source recipe":
  test "pins the kernel.org release tarball":
    let spec = registeredFetchSpec("ellSource")
    check spec.url == EllSourceUrl
    check spec.url.startsWith("https://www.kernel.org/pub/linux/libs/ell/")
    check spec.url.endsWith("/ell-" & EllVersion & ".tar.xz")
    check spec.hashHex == EllSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("ellSource")
    check versions.len == 1
    check versions[0].version == EllVersion
    check versions[0].sourceRevision == EllVersion
    check versions[0].sourceUrl == EllSourceUrl
    check versions[0].sourceRepository == EllSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("ellSource") == @EllNativeBuildDeps
    check registeredBuildDeps("ellSource").len == 0
    check registeredRuntimeDeps("ellSource").len == 0

  test "configures only the library":
    resetBuildActionRegistry()
    buildEllSourcePackage()
    let script = configureScript()
    check "../src/configure --prefix=/usr" in script
    for option in EllConfigureOptions:
      check option in script
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the shared library":
    let artifacts = registeredArtifacts("ellSource")
    check artifacts.mapIt(it.artifactName) == @["libEll"]
    check artifacts[0].packageName == "ellSource"
    check artifacts[0].kind == dakLibrary
