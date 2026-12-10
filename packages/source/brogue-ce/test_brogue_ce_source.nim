## Contract test for the from-source `brogueCeSource` recipe: the release
## pin, the declared dependencies, the terminal-only `make` variables and
## the staged layout. It does not replace a real build.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const ExpectedHash =
  "1ef0638fc5032c046778b9e8cfe747d69cb9c2508a846c19cfc56f5b8df93077"

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc buildActions(): seq[BuildActionDef] =
  resetBuildActionRegistry()
  buildBrogueCeSourcePackage()
  registeredBuildActions()

proc shellScripts(): seq[string] =
  for action in buildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"]:
      result.add(argv[2])

suite "brogueCeSource from-source recipe":
  test "pins a git archive of the 1.16 release commit":
    let spec = registeredFetchSpec("brogueCeSource")
    check spec.packageName == "brogueCeSource"
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/BrogueCE/BrogueCE.git"
    check spec.gitRevision == "66231522a04d5fc71f91e338582e295b1c680ab7"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ExpectedHash
    check spec.extractStrip == 0

  test "records the release version":
    let versions = registeredVersions("brogueCeSource")
    check versions.len == 1
    check versions[0].version == "1.16"
    check versions[0].sourceRevision == "v1.16"

  test "builds against the catalog's ncurses":
    check registeredBuildDeps("brogueCeSource") == @["ncurses >=6.0"]
    check registeredRuntimeDeps("brogueCeSource") == @["ncurses >=6.0"]
    for tool in ["make", "gcc >=11", "cmp", "sed"]:
      check tool in registeredAuthoredNativeBuildDeps("brogueCeSource")

  test "declares the brogue-ce launcher":
    let artifacts = registeredArtifacts("brogueCeSource")
    check artifacts.mapIt(it.artifactName) == @["brogue-ce"]
    check artifacts[0].kind == dakExecutable

  test "builds the terminal front end only, as a release":
    var makes = 0
    for action in buildActions():
      if action.call.packageName != "make":
        continue
      inc makes
      let vars = action.argValues("vars")
      for value in ["TERMINAL=YES", "GRAPHICS=NO", "RELEASE=YES", "CC=gcc",
                    "libs=-lm -lncursesw -ltinfow"]:
        check value in vars
      # The Makefile appends CFLAGS to its own `-std=c99`.
      check not vars.anyIt(it.startsWith("CFLAGS="))
      check not vars.anyIt(it.startsWith("SDL_CONFIG="))
      let targets = action.argValues("targets")
      check targets.len == 0 or targets == @["bin/brogue"]
    check makes == 2

  test "installs the game behind upstream's per-user launcher":
    let scripts = shellScripts()
    check scripts.anyIt(BrogueCeInstallCommand in it)
    let command = BrogueCeInstallCommand
    check "\"$root/libexec/brogue-ce/brogue\"" in command
    check "build/linux/brogue-multiuser.sh > \"$root/bin/brogue-ce\"" in command
    check "/../libexec/brogue-ce\"|'" in command
    check "keymap.txt" in command
