## Declaration and graph-shape tests for the slurp source recipe. They do
## not build slurp.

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

proc mesonSetupOptions(): seq[string] =
  resetBuildActionRegistry()
  buildSlurpSourcePackage()
  findMesonSetupAction().argByName("options").encodedValues()

suite "slurpSource source recipe":
  test "pins the signed upstream release tarball":
    let spec = registeredFetchSpec("slurpSource")
    check spec.packageName == "slurpSource"
    check spec.url == SlurpSourceUrl
    check spec.url.startsWith(
      "https://github.com/emersion/slurp/releases/download/v" & SlurpVersion &
      "/")
    check spec.url.endsWith("/slurp-" & SlurpVersion & ".tar.gz")
    check spec.hashHex == SlurpSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("slurpSource")
    check versions.len == 1
    check versions[0].version == SlurpVersion
    check versions[0].sourceRevision == "v" & SlurpVersion
    check versions[0].sourceUrl == SlurpSourceUrl
    check versions[0].sourceRepository == SlurpSourceRepository

  test "declares the complete dependency interface":
    check registeredAuthoredNativeBuildDeps("slurpSource") ==
      @SlurpNativeBuildDeps
    check registeredBuildDeps("slurpSource") == @SlurpBuildDeps
    check registeredRuntimeDeps("slurpSource") == @SlurpRuntimeDeps

  test "the scanner is a build-machine tool, the libraries are host-side":
    check "wayland-scanner" in registeredAuthoredNativeBuildDeps("slurpSource")
    check "wayland-scanner" notin registeredBuildDeps("slurpSource")
    for lib in ["wayland", "libxkbcommon", "cairo"]:
      check lib in registeredBuildDeps("slurpSource")
      check lib notin registeredAuthoredNativeBuildDeps("slurpSource")

  test "configures Meson with every option pinned and no fallbacks":
    let options = mesonSetupOptions()
    for option in SlurpMesonOptions:
      check option in options
    check "man-pages=disabled" in options
    check "werror=false" in options
    for option in options:
      check not option.endsWith("=auto")
    let setupAction = findMesonSetupAction()
    check setupAction.argByName("wrapMode").encodedValue == "nofallback"
    check setupAction.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "publishes the slurp executable":
    let artifacts = registeredArtifacts("slurpSource")
    check artifacts.mapIt(it.artifactName) == @["slurp"]
    check artifacts[0].packageName == "slurpSource"
    check artifacts[0].kind == dakExecutable

  test "declares no configurable":
    for key in registeredConfigKeys():
      check not key.startsWith("package.slurpSource.")
