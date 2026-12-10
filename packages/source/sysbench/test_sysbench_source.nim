## Interface and graph-shape tests for the sysbench source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "sysbenchSource source recipe":
  test "pins the 1.0.20 tag archive by content":
    let spec = registeredFetchSpec("sysbenchSource")
    check spec.url == SysbenchSourceUrl
    check spec.url.startsWith(
      "https://src.fedoraproject.org/repo/pkgs/sysbench/")
    check spec.url.endsWith("/sysbench-" & SysbenchVersion & ".tar.gz")
    check spec.hashHex == SysbenchSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sysbenchSource")
    check versions.len == 1
    check versions[0].version == SysbenchVersion
    check versions[0].sourceRevision == SysbenchVersion
    check versions[0].sourceUrl == SysbenchSourceUrl
    check versions[0].sourceRepository == SysbenchSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("sysbenchSource") ==
      @SysbenchNativeBuildDeps
    check registeredBuildDeps("sysbenchSource") == @SysbenchBuildDeps
    check registeredRuntimeDeps("sysbenchSource") == @SysbenchBuildDeps
    for tool in ["awk", "diff", "autoconf", "automake", "libtool"]:
      check tool notin registeredBuildDeps("sysbenchSource")
      check tool notin registeredRuntimeDeps("sysbenchSource")

  test "bootstraps and configures in the source tree":
    resetBuildActionRegistry()
    buildSysbenchSourcePackage()
    let script = configureAction().argValues("argv")[2]
    let configure = "../src/configure --prefix=/usr " &
      SysbenchConfigureOptions.join(" ")
    check configure in script
    check "cd src && " in script
    check "rm -rf -- " notin script
    check "autoreconf -fi" in script
    # The bundled LuaJIT and Concurrency Kit stay bundled.
    check "--with-system-" notin script
    # LuaJIT's Makefile is fixed before autoreconf and configure run.
    for patch in SysbenchSourcePatches:
      check patch in script
      check script.find(patch) < script.find("autoreconf -fi")
    check "-DLUA_ROOT=" in SysbenchSourcePatches[0]
    # libaio must have been found, or configure fails the build.
    let guard = "( " & SysbenchPostConfigureCommands[0] & " )"
    check guard in script
    check script.find(configure) < script.find(guard)

  test "keeps the build machine out of the binary":
    check "--without-gcc-arch" in SysbenchConfigureOptions
    check "--without-mysql" in SysbenchConfigureOptions
    resetBuildActionRegistry()
    buildSysbenchSourcePackage()
    let actions = @[configureAction()] & makeActions()
    check actions.len == 3
    for action in actions:
      check ("SOURCE_DATE_EPOCH", "1587743507") in action.env
      check ("GIT_DIR", "/dev/null") in action.env

  test "builds and installs from the configured tree":
    resetBuildActionRegistry()
    buildSysbenchSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check action.argValues("vars").anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the sysbench command":
    let artifacts = registeredArtifacts("sysbenchSource")
    check artifacts.mapIt(it.artifactName) == @["sysbench"]
    check artifacts[0].packageName == "sysbenchSource"
    check artifacts[0].kind == dakExecutable
