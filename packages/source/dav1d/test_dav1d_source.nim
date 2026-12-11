## Contract tests for the dav1d source recipe and its canonical interface.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/dav1d/repro" as dav1dInterface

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

suite "dav1dSource source recipe":
  test "the canonical interface names the library and the CLI":
    discard dav1dInterface.dav1d
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "dav1d":
        found = true
        check pkg.libraries.len == 1
        check pkg.libraries[0].name == "libdav1d"
        check pkg.libraries[0].kind == lkShared
        check pkg.executables.len == 1
    check found

  test "pins the VideoLAN release tarball by its published SHA-256":
    let spec = registeredFetchSpec("dav1dSource")
    check spec.url == Dav1dSourceUrl
    check spec.url.startsWith("https://downloads.videolan.org/pub/videolan/dav1d/")
    check spec.url.endsWith("/dav1d-" & Dav1dVersion & ".tar.xz")
    check spec.hashHex == Dav1dSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("dav1dSource")
    check versions.len == 1
    check versions[0].version == Dav1dVersion
    check versions[0].sourceRevision == Dav1dVersion
    check versions[0].sourceRepository == Dav1dSourceRepository

  test "declares meson, ninja and nasm for the x86 assembly":
    check registeredAuthoredNativeBuildDeps("dav1dSource") ==
      @Dav1dNativeBuildDeps
    # Declared whatever `enableAsm` says: dependency blocks do not read
    # options.
    check "nasm >=2.14" in registeredAuthoredNativeBuildDeps("dav1dSource")
    check registeredBuildDeps("dav1dSource").len == 0
    check registeredRuntimeDeps("dav1dSource").len == 0

  test "default options build the tools and the assembly, no tests":
    check dav1dConfigureOptions(true, true) == @[
      "default_library=shared", "enable_tests=false",
      "enable_examples=false", "enable_docs=false",
      "xxhash_muxer=disabled", "enable_tools=true", "enable_asm=true"]
    check "enable_asm=false" in dav1dConfigureOptions(true, false)
    check "enable_tools=false" in dav1dConfigureOptions(false, true)

  test "configures Meson with the default options and no downloads":
    resetBuildActionRegistry()
    buildDav1dSourcePackage()
    let setupAction = findMesonSetupAction()
    let options = setupAction.argByName("options").encodedValues()
    for option in dav1dConfigureOptions(true, true):
      check option in options
    check setupAction.argByName("wrapMode").encodedValue == "nodownload"
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "exports the library and the CLI":
    let artifacts = registeredArtifacts("dav1dSource")
    check artifacts.len == 2
    var names: seq[string]
    for a in artifacts:
      names.add(a.artifactName)
    check "libdav1d" in names
    check "dav1d" in names

  test "declares its build options with their defaults":
    check readConfigurable[bool]("package.dav1dSource.withTools") == true
    check readConfigurable[bool]("package.dav1dSource.enableAsm") == true
