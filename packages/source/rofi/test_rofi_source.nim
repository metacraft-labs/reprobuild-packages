## Interface and graph-shape tests for the rofi source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc findMesonSetupAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      return action
  raise newException(ValueError, "meson setup action not found")

suite "rofiSource source recipe":
  test "pins the upstream release tarball with its subprojects":
    let spec = registeredFetchSpec("rofiSource")
    check spec.url == RofiSourceUrl
    # The release asset, not the tag archive: only the former carries the
    # libgwater and libnkutils subprojects.
    check spec.url.startsWith(RofiSourceRepository & "/releases/download/" &
      RofiVersion & "/")
    check "/archive/" notin spec.url
    check spec.hashHex == RofiSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("rofiSource")
    check versions.len == 1
    check versions[0].version == RofiVersion
    check versions[0].sourceRevision == RofiVersion
    check versions[0].sourceUrl == RofiSourceUrl
    check versions[0].sourceRepository == RofiSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("rofiSource") ==
      @RofiNativeBuildDeps
    check registeredBuildDeps("rofiSource") == @RofiBuildDeps
    check registeredRuntimeDeps("rofiSource") == @RofiRuntimeDeps

  test "asks for the wayland-protocols release with ext-foreign-toplevel-list":
    # The Wayland backend always compiles that staging protocol, new in 1.32.
    check "wayland-protocols >=1.32" in registeredBuildDeps("rofiSource")
    check "wayland-protocols >=1.17" notin registeredBuildDeps("rofiSource")

  test "builds the Wayland backend without the X11 stack":
    let deps = registeredBuildDeps("rofiSource") &
      registeredAuthoredNativeBuildDeps("rofiSource")
    for dep in deps:
      check not dep.startsWith("libxcb")
      check not dep.startsWith("xcb-util")
      check not dep.startsWith("libx11")
      check not dep.startsWith("libstartup-notification")
    resetBuildActionRegistry()
    buildRofiSourcePackage()
    let setupAction = findMesonSetupAction()
    let options = setupAction.argByName("options").encodedValues()
    for option in RofiConfigureOptions:
      check option in options
    check "xcb=disabled" in options
    check "wayland=enabled" in options
    check "imdkit=false" in options
    check setupAction.argByName("wrapMode").encodedValue == "nofallback"
    check setupAction.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake", "make"]

  test "publishes the rofi executable":
    let artifacts = registeredArtifacts("rofiSource")
    check artifacts.mapIt(it.artifactName) == @["rofi"]
    check artifacts[0].packageName == "rofiSource"
    check artifacts[0].kind == dakExecutable
