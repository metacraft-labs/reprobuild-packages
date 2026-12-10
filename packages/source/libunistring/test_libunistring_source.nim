## Contract tests for the libunistring source recipe.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureScript(): string =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

suite "libunistringSource source recipe":
  test "pins the signed GNU release tarball":
    let spec = registeredFetchSpec("libunistringSource")
    check spec.url == LibunistringSourceUrl
    check spec.url ==
      "https://ftp.gnu.org/gnu/libunistring/libunistring-1.5.tar.xz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == LibunistringSourceHash
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the upstream release":
    let versions = registeredVersions("libunistringSource")
    check versions.len == 1
    check versions[0].version == LibunistringVersion
    check versions[0].sourceRevision == "v1.5"
    check versions[0].sourceUrl == LibunistringSourceUrl
    check versions[0].sourceRepository == LibunistringSourceRepository

  test "declares the configure utilities as build-machine tools":
    check registeredAuthoredNativeBuildDeps("libunistringSource") ==
      @LibunistringNativeBuildDeps
    check registeredBuildDeps("libunistringSource").len == 0

  test "configures a shared-only build":
    resetBuildActionRegistry()
    buildLibunistringSourcePackage()
    check configureScript().endsWith("/configure --prefix=/usr " &
      LibunistringConfigureOptions.join(" ") &
      " && : > .repro-configure.stamp")

  test "lets make rewrite libunistring.sym in the source tree":
    ## lib/Makefile regenerates $(srcdir)/libunistring.sym from headers the
    ## build directory generates, so even an out-of-tree make writes there.
    resetBuildActionRegistry()
    resetTargetExportRegistry()
    buildLibunistringSourcePackage()
    var makeActions = 0
    for action in registeredBuildActions():
      if action.call.packageName == "make":
        inc makeActions
        check action.readOnlyRoots.len == 0
    check makeActions == 2

  test "publishes the shared library":
    let artifacts = registeredArtifacts("libunistringSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "libunistring"
    check artifacts[0].kind == dakLibrary
