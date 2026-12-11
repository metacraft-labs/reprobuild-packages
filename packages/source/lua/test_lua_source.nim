## Contract test for the from-source `luaSource` recipe: the release pin,
## the declared tools and artifacts, and the `make` variables that pick
## upstream's Linux build and stage its install. It does not replace a
## real build.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const ExpectedHash =
  "4f18ddae154e793e46eeab727c59ef1c0c0c2b744e7b94219710d76f530629ae"

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc buildActions(): seq[BuildActionDef] =
  resetBuildActionRegistry()
  buildLuaSourcePackage()
  registeredBuildActions()

proc makeActions(): seq[BuildActionDef] =
  for action in buildActions():
    if action.call.packageName == "make":
      result.add(action)

proc prepareScript(): string =
  for action in buildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "cp -aL " in argv[2]:
      return argv[2]
  raise newException(ValueError, "source preparation action not found")

suite "luaSource from-source recipe":
  test "pins the lua.org release tarball":
    let spec = registeredFetchSpec("luaSource")
    check spec.packageName == "luaSource"
    check spec.kind == dfkTarball
    check spec.url == "https://www.lua.org/ftp/lua-5.4.8.tar.gz"
    check spec.url == LuaSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ExpectedHash
    check spec.extractStrip == 1

  test "records the release NetHack 5.0.0 embeds":
    let versions = registeredVersions("luaSource")
    check versions.len == 1
    check versions[0].version == "5.4.8"
    check LuaVersion == "5.4.8"

  test "needs only the C toolchain and upstream's install tools":
    for tool in ["make", "gcc >=11", "sed", "grep", "mkdir",
                 "install-file"]:
      check tool in registeredAuthoredNativeBuildDeps("luaSource")
    check registeredBuildDeps("luaSource").len == 0
    check registeredRuntimeDeps("luaSource").len == 0

  test "declares the interpreter, the compiler and the library":
    var executables, libraries: seq[string]
    for artifact in registeredArtifacts("luaSource"):
      if artifact.kind == dakExecutable:
        executables.add(artifact.artifactName)
      elif artifact.kind == dakLibrary:
        libraries.add(artifact.artifactName)
    check executables == @["lua", "luac"]
    check libraries == @["libLua"]

  test "builds upstream's Linux target with position-independent code":
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argValues("vars")
      check "PLAT=linux" in vars
      check "MYCFLAGS=-fPIC" in vars
      check not vars.anyIt(it.startsWith("CFLAGS="))
      check not vars.anyIt(it.startsWith("CC="))
      let targets = action.argValues("targets")
      if targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
        check "INSTALL_TOP=$(DESTDIR)/usr" in vars
        check "INSTALL_MAN=$(DESTDIR)/usr/share/man/man1" in vars
      else:
        inc builds
        check not vars.anyIt(it.startsWith("INSTALL_TOP="))
    check builds == 1
    check installs == 1

  test "moves the module search root to the prefix before the build":
    let script = prepareScript()
    check LuaRootPatch in script
    check "luaconf.h" in LuaRootPatch
    check "\"/usr/\"" in LuaRootPatch
    # Under `set -e`, only separate commands make a failed edit stop the
    # build; a failure before the end of an `&&` list would be ignored.
    check " && " notin LuaRootPatch
