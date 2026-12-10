## Contract test for the from-source `nethackSource` recipe: the release
## pin, the declared dependencies (Lua 5.4.8 among them), the tty-only
## `make` variables, the source edits and the staged layout. It does not
## replace a real build.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const ExpectedHash =
  "2959b7886aac76185b90aea0c9f80d14343f604de0ae96b3dd2a760f7ab3bde9"

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc buildActions(): seq[BuildActionDef] =
  resetBuildActionRegistry()
  buildNethackSourcePackage()
  registeredBuildActions()

proc shellScripts(): seq[string] =
  for action in buildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"]:
      result.add(argv[2])

proc prepareScript(): string =
  for script in shellScripts():
    if "cp -aL " in script:
      return script
  raise newException(ValueError, "source preparation action not found")

suite "nethackSource from-source recipe":
  test "pins the nethack.org release tarball":
    let spec = registeredFetchSpec("nethackSource")
    check spec.packageName == "nethackSource"
    check spec.kind == dfkTarball
    check spec.url ==
      "https://www.nethack.org/download/5.0.0/nethack-500-src.tgz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ExpectedHash
    check spec.extractStrip == 1

  test "records the release version":
    let versions = registeredVersions("nethackSource")
    check versions.len == 1
    check versions[0].version == "5.0.0"
    check versions[0].sourceRevision == "NetHack-5.0.0_Released"

  test "builds against the catalog's ncurses and Lua 5.4.8":
    check registeredBuildDeps("nethackSource") ==
      @["ncurses >=6.0", "lua >=5.4.8 <5.4.9"]
    # liblua is static: the game needs no Lua at runtime.
    check registeredRuntimeDeps("nethackSource") == @["ncurses >=6.0", "gzip"]
    for tool in ["make", "gcc >=11", "sed", "awk", "grep"]:
      check tool in registeredAuthoredNativeBuildDeps("nethackSource")

  test "declares the nethack launcher":
    let artifacts = registeredArtifacts("nethackSource")
    check artifacts.mapIt(it.artifactName) == @["nethack"]
    check artifacts[0].kind == dakExecutable

  test "builds the tty port only, serially, without probing the host":
    var builds, installs = 0
    for action in buildActions():
      if action.call.packageName != "make":
        continue
      let vars = action.argValues("vars")
      for value in ["WANT_WIN_TTY=1", "WANT_DEFAULT=tty", "PREFIX=/usr",
                    "HACKDIR=/usr/lib/nethack",
                    "CURSESLIB=-lncursesw -ltinfow", "NO_NHUUID=1",
                    "GIT_HASH=", "TESTGDBPATH=/nonexistent"]:
        check value in vars
      for port in ["WANT_WIN_CURSES", "WANT_WIN_X11", "WANT_WIN_QT"]:
        check not vars.anyIt(it.startsWith(port))
      let targets = action.argValues("targets")
      if targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
        check "INSTDIR=$(DESTDIR)/usr/lib/nethack" in vars
        check "VARDIR=$(DESTDIR)/usr/lib/nethack" in vars
        check "SHELLDIR=$(DESTDIR)/usr/bin" in vars
        check "VARFILEPERM=0644" in vars
      else:
        inc builds
        check not vars.anyIt(it.startsWith("INSTDIR="))
    check builds == 1
    check installs == 1

  test "edits the tree before writing the Makefiles":
    let script = prepareScript()
    var last = -1
    for patch in [NethackConfigPatch, NethackSysconfPatch,
                  NethackCompressPatch, NethackTopMakefilePatch,
                  NethackSrcMakefilePatch, NethackLuaHeaderPatch]:
      let at = script.find(patch)
      check at > last
      last = at
    let setup = script.find("(cd src && sh sys/unix/setup.sh sys/unix/hints/linux.500)")
    check setup > last
    check setup < script.find("cp -aL ")

  test "every check in a patch can stop the build":
    # The patches run under `set -e`, which ignores a failure anywhere but
    # in the last command of an `&&` list and never stops on `! cmd`.
    for patch in [NethackConfigPatch, NethackSysconfPatch,
                  NethackCompressPatch, NethackTopMakefilePatch,
                  NethackSrcMakefilePatch, NethackLuaHeaderPatch]:
      check " && " notin patch
      check "! grep" notin patch
    check "then echo 'config.h still defines CHDIR' >&2; exit 1; fi" in
      NethackConfigPatch

  test "links the catalog's Lua instead of a bundled copy":
    check "LUALIBS = -llua -lm $(DLLIB)" in NethackSrcMakefilePatch
    check "include/nhlua.h:|" in NethackTopMakefilePatch
    check "#include <lua.h>" in NethackLuaHeaderPatch
    check "LUA_VERSION_RELEASE_NUM != 50408" in NethackLuaHeaderPatch
    check "(lua_error) (lua_State *L) NORETURN;" in NethackLuaHeaderPatch

  test "plays in the user's directory, not the read-only HACKDIR":
    check "/define CHDIR/d" in NethackConfigPatch
    check "#define REPRODUCIBLE_BUILD" in NethackConfigPatch
    check NethackSourceDateEpoch == "1777740445"
    let scripts = shellScripts()
    check scripts.anyIt(NethackInstallCommand in it)
    check "playground=\"${XDG_CONFIG_HOME:-$HOME/.config}/nethack\"" in
      NethackInstallCommand
    check "exec \"$hackdir/nethack\" \"$@\"" in NethackInstallCommand
    check "Guidebook.txt" in NethackInstallCommand
