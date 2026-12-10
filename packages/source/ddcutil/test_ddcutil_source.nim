## Interface and graph-shape tests for the ddcutil source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

suite "ddcutilSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("ddcutilSource")
    check spec.url == DdcutilSourceUrl
    check spec.url == "https://www.ddcutil.com/tarballs/ddcutil-3.0.2.tar.gz"
    check spec.hashHex == DdcutilSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("ddcutilSource")
    check versions.len == 1
    check versions[0].version == DdcutilVersion
    check versions[0].sourceRevision == "v" & DdcutilVersion
    check versions[0].sourceUrl == DdcutilSourceUrl
    check versions[0].sourceRepository == DdcutilSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("ddcutilSource") ==
      @DdcutilNativeBuildDeps
    check registeredBuildDeps("ddcutilSource") == @DdcutilBuildDeps
    check registeredRuntimeDeps("ddcutilSource").len == 0

  test "builds against the catalog's jansson and libudev":
    let deps = registeredBuildDeps("ddcutilSource")
    check "jansson >=2.0" in deps
    check "libudev" in deps
    check "pkg-config" in registeredAuthoredNativeBuildDeps("ddcutilSource")
    for dep in deps:
      check not dep.startsWith("systemd")

  test "runs the shipped configure with upstream's features pinned":
    resetBuildActionRegistry()
    buildDdcutilSourcePackage()
    let script = configureAction().argValues("argv")[2]
    # The tarball ships a generated configure; nothing regenerates it.
    check "autoreconf" notin script
    check script.endsWith("../src/configure --prefix=/usr " &
      DdcutilConfigureOptions.join(" ") & " && : > .repro-configure.stamp")
    for feature in ["lib", "udev", "usb", "drm", "dbus", "x11"]:
      check ("--enable-" & feature) in DdcutilConfigureOptions
    check "--disable-systemd" in DdcutilConfigureOptions
    check "--disable-build-timestamp" in DdcutilConfigureOptions
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the command and the shared library":
    let artifacts = registeredArtifacts("ddcutilSource")
    check artifacts.mapIt(it.artifactName) == @["ddcutil", "libddcutil"]
    for artifact in artifacts:
      check artifact.packageName == "ddcutilSource"
    check artifacts[0].kind == dakExecutable
    check artifacts[1].kind == dakLibrary
