## Interface and graph-shape tests for the fio source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc prepareScript(): string =
  ## The configure edge: configure in the source tree, then copy it.
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "cp -aL src/. build/" in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

suite "fioSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("fioSource")
    check spec.url == FioSourceUrl
    check spec.url == "https://brick.kernel.dk/snaps/fio-3.43.tar.bz2"
    check spec.hashHex == FioSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("fioSource")
    check versions.len == 1
    check versions[0].version == FioVersion
    check versions[0].sourceRevision == "fio-" & FioVersion
    check versions[0].sourceUrl == FioSourceUrl
    check versions[0].sourceRepository == FioSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("fioSource") ==
      @FioNativeBuildDeps
    check registeredBuildDeps("fioSource") == @FioBuildDeps
    check registeredRuntimeDeps("fioSource") == @FioBuildDeps

  test "configures in the source tree with portable, closed probes":
    resetBuildActionRegistry()
    buildFioSourcePackage()
    let script = prepareScript()
    let configure = "(cd src && libaio=yes ./configure " &
      FioConfigureOptions.join(" ") & ")"
    check configure in script
    check "--disable-native" in FioConfigureOptions
    check "--enable-libnbd" notin script
    # The configured tree is checked before it is copied.
    for feature in ["CONFIG_LIBAIO", "CONFIG_ZLIB"]:
      let guard = "grep -qx '" & feature & "=y' src/config-host.mak"
      check guard in script
      check script.find(configure) < script.find(guard)
      check script.find(guard) < script.find("cp -aL src/. build/")
    check "../src/configure" notin script

  test "builds and installs with the configured prefix":
    resetBuildActionRegistry()
    buildFioSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName != "make":
        continue
      let vars = action.argValues("vars")
      check vars.allIt(it.startsWith("DESTDIR="))
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes the fio command":
    let artifacts = registeredArtifacts("fioSource")
    check artifacts.mapIt(it.artifactName) == @["fio"]
    check artifacts[0].packageName == "fioSource"
    check artifacts[0].kind == dakExecutable
