## Interface and graph-shape tests for the iwd source recipe.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc configureScript(): string =
  ## The `sh -c` body of the out-of-tree configure action.
  for action in registeredBuildActions():
    for argument in action.call.arguments:
      if argument.name == "argv" and "/configure " in argument.encodedValue:
        return argument.encodedValue.split('\x1f')[^1]
  raise newException(ValueError, "configure action not found")

suite "iwdSource source recipe":
  test "pins the kernel.org release tarball":
    let spec = registeredFetchSpec("iwdSource")
    check spec.url == IwdSourceUrl
    check spec.url.startsWith(
      "https://www.kernel.org/pub/linux/network/wireless/")
    check spec.url.endsWith("/iwd-" & IwdVersion & ".tar.xz")
    check spec.hashHex == IwdSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("iwdSource")
    check versions.len == 1
    check versions[0].version == IwdVersion
    check versions[0].sourceRevision == IwdVersion
    check versions[0].sourceUrl == IwdSourceUrl
    check versions[0].sourceRepository == IwdSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("iwdSource") == @IwdNativeBuildDeps
    check registeredBuildDeps("iwdSource") == @IwdBuildDeps
    check registeredRuntimeDeps("iwdSource") == @IwdBuildDeps

  test "links the external ell at the release iwd requires":
    check "ell >=0.77" in registeredBuildDeps("iwdSource")
    check "--enable-external-ell" in IwdConfigureOptions

  test "installs units and D-Bus policy under its own /usr":
    resetBuildActionRegistry()
    buildIwdSourcePackage()
    let script = configureScript()
    check "../src/configure --prefix=/usr" in script
    for option in IwdConfigureOptions:
      check option in script
    check "--with-systemd-unitdir=/usr/lib/systemd/system" in script
    check "--with-dbus-datadir=/usr/share" in script
    check "--with-dbus-busdir=/usr/share/dbus-1/system-services" in script
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "applies every vendored fix before configuring, once":
    let recipeDir = currentSourcePath().parentDir
    let onDisk = toSeq(walkFiles(recipeDir / "patches" / "*.patch"))
      .mapIt("patches/" & it.extractFilename).sorted()
    check onDisk == @IwdPatches
    let command = iwdPatchCommand()
    for patch in IwdPatches:
      check ("../" & patch) in command
    check "GIT_CEILING_DIRECTORIES" in command
    check "--reverse --check" in command

    resetBuildActionRegistry()
    buildIwdSourcePackage()
    let script = configureScript()
    check command in script
    check script.find(command) < script.find("../src/configure")

  test "publishes the daemon and the client":
    let artifacts = registeredArtifacts("iwdSource")
    check artifacts.mapIt(it.artifactName) == @["iwdDaemon", "iwctl"]
    for artifact in artifacts:
      check artifact.packageName == "iwdSource"
      check artifact.kind == dakExecutable
