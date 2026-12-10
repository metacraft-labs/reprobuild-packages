## Contract tests for the jed source recipe: the pinned release, the S-Lang
## dependency, and the configure and make arguments that keep the build off
## the build machine's directories.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../source_recipe_paths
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

proc emitted(): seq[BuildActionDef] =
  resetBuildActionRegistry()
  buildJedSourcePackage()
  registeredBuildActions()

proc configureScript(): string =
  for action in emitted():
    if action.commandStatsId == "autotools_package.configure":
      let argv = action.argByName("argv").encodedValues()
      if argv.len >= 3:
        return argv[2]
  raise newException(ValueError, "jed configure action is missing")

suite "jedSource source recipe":
  test "pins the upstream 0.99-19 release archive":
    let spec = registeredFetchSpec("jedSource")
    check spec.url == "https://www.jedsoft.org/releases/jed/jed-0.99-19.tar.bz2"
    check spec.hashHex ==
      "97a339ce2fb0a446767ee550786e6914fa2e8cdbad39a402e48368cd0d6b5763"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("jedSource")
    check versions.len == 1
    check versions[0].version == JedVersion
    check versions[0].sourceRevision == JedVersion
    check versions[0].sourceRepository == JedSourceRepository

  test "declares the complete dependency interface":
    check registeredAuthoredNativeBuildDeps("jedSource") == @JedNativeBuildDeps
    check registeredBuildDeps("jedSource") == @JedBuildDeps
    check registeredRuntimeDeps("jedSource") == @JedBuildDeps

  test "configure utilities are build-machine dependencies only":
    for tool in ["awk", "cmp", "diff"]:
      check tool in registeredAuthoredNativeBuildDeps("jedSource")
      check tool notin registeredBuildDeps("jedSource")
      check tool notin registeredRuntimeDeps("jedSource")

  test "builds the terminal editor only":
    let deps = registeredBuildDeps("jedSource")
    for absent in ["libx11", "libxft", "libxext", "gpm", "gtk"]:
      check not deps.anyIt(it.startsWith(absent))
    let artifacts = registeredArtifacts("jedSource")
    check artifacts.mapIt(it.artifactName) == @["jed"]
    check artifacts[0].kind == dakExecutable

suite "jedSource build arguments":
  test "configure gets every option, in order, in the source tree":
    let script = configureScript()
    var previous = -1
    for option in jedConfigureOptions():
      let position = script.find(option)
      check position > previous
      previous = position
    check "rm -rf" notin script

  test "S-Lang comes from the slang recipe's install mirror":
    let options = jedConfigureOptions()
    check "--with-slanginc=" &
      sourcePackageInstallPath("slang", "usr", "include") in options
    check "--with-slanglib=" &
      sourcePackageInstallPath("slang", "usr", "lib") in options
    for option in options:
      check not option.startsWith("--with-slang=")
    check "JED_ROOT=/usr/share/jed" in options

  test "the terminfo choice does not depend on the build machine":
    check "s|^TERMCAP=-ltermcap$|TERMCAP=|" in configureScript()

  test "the install's directory script survives a parallel make":
    let script = configureScript()
    check "src/autoconf/mkinsdir.sh" in script
    check "|mkdir -p " in script

  test "make runs serially, for the compile and the install":
    var makes = 0
    for action in emitted():
      if action.call.packageName == "make":
        inc makes
        check ("MAKEFLAGS", "-j1") in action.env
    check makes == 2

  test "configure's S-Lang rpath is cleared for the compile and the install":
    var makes = 0
    for action in emitted():
      if action.call.packageName == "make":
        inc makes
        check "RPATH=" in action.argByName("vars").encodedValues()
    check makes == 2
