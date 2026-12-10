## Interface, closure and graph-shape tests for the inotify-tools source
## recipe.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor

import ./repro

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc cargoActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "cargo":
      result.add(action)

suite "inotifyToolsSource source recipe":
  test "pins upstream's release tarball":
    let spec = registeredFetchSpec("inotifyToolsSource")
    check spec.url == InotifyToolsSourceUrl
    check spec.url.startsWith(InotifyToolsSourceRepository &
      "/releases/download/" & InotifyToolsVersion & "/")
    check spec.hashHex == InotifyToolsSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("inotifyToolsSource")
    check versions.len == 1
    check versions[0].version == InotifyToolsVersion
    check versions[0].sourceRevision == InotifyToolsVersion
    check versions[0].sourceUrl == InotifyToolsSourceUrl
    check versions[0].sourceRepository == InotifyToolsSourceRepository

  test "declares the Rust toolchain, a linker driver and the version stamp's tools":
    check registeredAuthoredNativeBuildDeps("inotifyToolsSource") ==
      @InotifyToolsNativeBuildDeps
    check registeredBuildDeps("inotifyToolsSource").len == 0
    check registeredRuntimeDeps("inotifyToolsSource").len == 0
    # A Makefile driver would hand the recipe to the make convention, which
    # does not vendor the crate closure.
    for dep in registeredAuthoredNativeBuildDeps("inotifyToolsSource"):
      check not dep.startsWith("make")

  test "builds and installs the tools' workspace member offline":
    resetBuildActionRegistry()
    buildInotifyToolsSourcePackage()
    let actions = cargoActions()
    check actions.len == 2
    var builds, installs = 0
    for action in actions:
      check action.argByName("locked").encodedValue == "true"
      check action.argByName("offline").encodedValue == "true"
      if action.id.startsWith("cargo-build-"):
        inc builds
        check action.argByName("package").encodedValue == InotifyToolsCrate
      elif action.id.startsWith("cargo-install-"):
        inc installs
        check action.argByName("path").encodedValue.endsWith(
          "/" & InotifyToolsCrateDir)
    check builds == 1
    check installs == 1

  test "publishes the two tools":
    let artifacts = registeredArtifacts("inotifyToolsSource")
    check artifacts.mapIt(it.artifactName) == @InotifyToolsExecutables
    for artifact in artifacts:
      check artifact.packageName == "inotifyToolsSource"
      check artifact.kind == dakExecutable

suite "inotify-tools vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "vendors exactly the locked libc crate":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 1
    check plan[0].name == "libc"
    check plan[0].version == "0.2.183"
    check plan[0].url ==
      "https://static.crates.io/crates/libc/libc-0.2.183.crate"
    check plan[0].sha256 ==
      "b5b646652bf6661599e1da8901b3b9522896f01e736bad5f723fe7a3a27f899d"
    check plan[0].directoryName == "libc-0.2.183"
