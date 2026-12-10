## Contract test for the from-source `angbandSource` recipe: the release
## pin, the declared dependencies, the curses-only configure line and the
## check that configure found curses. It does not replace a real build.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const ExpectedHash =
  "8c0ffa2b85d74bd0cc273752f61c0440dba93323cd790be460f90c8dced7cbf4"

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc buildActions(): seq[BuildActionDef] =
  resetBuildActionRegistry()
  buildAngbandSourcePackage()
  registeredBuildActions()

proc configureCommand(): string =
  for action in buildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "configure --prefix=/usr " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

suite "angbandSource from-source recipe":
  test "pins the GitHub release tarball":
    let spec = registeredFetchSpec("angbandSource")
    check spec.packageName == "angbandSource"
    check spec.kind == dfkTarball
    check spec.url ==
      "https://github.com/angband/angband/releases/download/4.2.6/Angband-4.2.6.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ExpectedHash
    check spec.extractStrip == 1

  test "records the release version":
    let versions = registeredVersions("angbandSource")
    check versions.len == 1
    check versions[0].version == "4.2.6"
    check AngbandVersion == "4.2.6"

  test "builds against the catalog's ncurses":
    check registeredBuildDeps("angbandSource") == @["ncurses >=6.0"]
    check registeredRuntimeDeps("angbandSource") == @["ncurses >=6.0"]
    for tool in ["awk", "diff", "make", "gcc >=11", "grep"]:
      check tool in registeredAuthoredNativeBuildDeps("angbandSource")

  test "declares the angband executable":
    let artifacts = registeredArtifacts("angbandSource")
    check artifacts.mapIt(it.artifactName) == @["angband"]
    check artifacts[0].kind == dakExecutable

  test "configures in place, curses only, with the binary in /usr/bin":
    let command = configureCommand()
    # The build directory is the source tree: configure runs from `src` as
    # `../src/configure`, which autoconf treats as an in-place build.
    check "mkdir -p src && cd src && " in command
    check "../src/configure --prefix=/usr --bindir=/usr/bin --disable-x11 " &
      "ac_cv_path_NCURSES_CONFIG=no" in command
    for flag in ["--enable-sdl", "--enable-sdl2", "--enable-x11"]:
      check (flag & " ") notin (command & " ")

  test "refuses a build where configure could not use curses":
    check AngbandCursesCheck in configureCommand()
    check "USE_GCU" in AngbandCursesCheck

  test "make does not override upstream's C flags":
    var makes = 0
    for action in buildActions():
      if action.call.packageName == "make":
        inc makes
        check not action.argValues("vars").anyIt(it.startsWith("CFLAGS="))
    check makes == 2

  test "pins the compile date the borg records":
    check AngbandSourceDateEpoch == "1765864758"
