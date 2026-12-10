## Interface and graph-shape tests for the bemenu source recipe.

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

proc makeVarsOfBuild(): seq[string] =
  ## The make variables of the compile action, after checking that exactly
  ## one compile and one install action carry the same ones.
  var builds, installs = 0
  for action in registeredBuildActions():
    if action.call.packageName != "make":
      continue
    let vars = action.argByName("vars").encodedValues()
    let targets = action.argByName("targets").encodedValues()
    if targets.len == 0:
      inc builds
      result = vars
    elif targets == @["install"]:
      inc installs
      check vars.anyIt(it.startsWith("DESTDIR="))
  check builds == 1
  check installs == 1

suite "bemenuSource source recipe":
  test "pins the signed upstream release tarball":
    let spec = registeredFetchSpec("bemenuSource")
    check spec.url == BemenuSourceUrl
    check spec.url.startsWith(BemenuSourceRepository & "/releases/download/" &
      BemenuVersion & "/")
    check spec.hashHex == BemenuSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("bemenuSource")
    check versions.len == 1
    check versions[0].version == BemenuVersion
    check versions[0].sourceRevision == BemenuVersion
    check versions[0].sourceUrl == BemenuSourceUrl
    check versions[0].sourceRepository == BemenuSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("bemenuSource") ==
      @BemenuNativeBuildDeps
    check registeredBuildDeps("bemenuSource") == @BemenuBuildDeps
    check registeredRuntimeDeps("bemenuSource") == @BemenuRuntimeDeps
    for dep in registeredBuildDeps("bemenuSource"):
      check not dep.startsWith("libx11")
      # Upstream states no version floor for these.
      check not dep.startsWith("wayland >=")
      check not dep.startsWith("libxkbcommon >=")

  test "the renderer configurables are registered and default to on":
    check readConfigurable[bool](BemenuCursesConfigKey) == true
    check readConfigurable[bool](BemenuWaylandConfigKey) == true
    check bemenuRenderers() ==
      @["bemenu-renderer-curses.so", "bemenu-renderer-wayland.so"]

  test "builds the clients and the curses and Wayland renderers":
    resetBuildActionRegistry()
    buildBemenuSourcePackage()
    let vars = makeVarsOfBuild()
    for value in bemenuMakeVars():
      check value in vars
    check "renderers=bemenu-renderer-curses.so bemenu-renderer-wayland.so" in
      vars
    check "GIT_SHA1=nogit" in vars
    check not vars.anyIt("x11" in it)
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "turning a renderer off drops it from the build":
    setConfigurable[bool](BemenuCursesConfigKey, false)
    try:
      check not bemenuCursesRequested()
      resetBuildActionRegistry()
      buildBemenuSourcePackage()
      check "renderers=bemenu-renderer-wayland.so" in makeVarsOfBuild()
    finally:
      resetConfigurable(BemenuCursesConfigKey)
    check bemenuCursesRequested()

  test "publishes the bemenu executable":
    let artifacts = registeredArtifacts("bemenuSource")
    check artifacts.mapIt(it.artifactName) == @["bemenu"]
    check artifacts[0].packageName == "bemenuSource"
    check artifacts[0].kind == dakExecutable
