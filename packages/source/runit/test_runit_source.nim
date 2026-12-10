## Contract tests for the runit source recipe: the release pin, the
## dependency interface, the source preparation and its ``staticInit``
## option, the Makefile invocation and the published commands. They inspect
## the registered graph; they do not build the package.

import std/[algorithm, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro as runitRecipe
import ../../interfaces/runit/repro as runitInterface

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc prepareScript(): string =
  ## The configure edge's script: the source patches, then the copy into
  ## the build tree.
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        ".repro-configure.stamp" in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

proc executables(packageName: string): seq[string] =
  for artifact in registeredArtifacts(packageName):
    if artifact.kind == dakExecutable:
      result.add(artifact.artifactName)
  result.sort()

suite "runitSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("runitSource")
    check spec.url == RunitSourceUrl
    check spec.hashHex == RunitSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    ## `admin/runit-2.3.1/` holds the package root.
    check spec.extractStrip == 2

    let versions = registeredVersions("runitSource")
    check versions.len == 1
    check versions[0].version == RunitVersion
    check versions[0].sourceRevision == RunitSourceRevision
    check versions[0].sourceUrl == RunitSourceUrl
    check versions[0].sourceRepository == RunitSourceRepository

  test "needs a C toolchain and no libraries":
    check registeredAuthoredNativeBuildDeps("runitSource") ==
      @RunitNativeBuildDeps
    check registeredBuildDeps("runitSource").len == 0
    check registeredRuntimeDeps("runitSource").len == 0

  test "declares the staticInit configurable, off by default":
    check RunitStaticInitConfigKey in registeredConfigKeys()
    check readConfigurable[bool](RunitStaticInitConfigKey) == false
    check not staticInitRequested()

  test "prepares a dynamically linked build by default":
    resetBuildActionRegistry()
    buildRunitSourcePackage()
    let script = prepareScript()
    for patch in runitSourcePatches(staticInit = false):
      check patch in script
    check "#define RUNIT \"/usr/bin/runit\"" in script
    check "sed -i 's,-static,,g' ./src/src/Makefile" in script
    check "cp -aL src/. build/" in script

  test "overriding staticInit keeps upstream's static link":
    setConfigurable[bool](RunitStaticInitConfigKey, true)
    try:
      check staticInitRequested()
      resetBuildActionRegistry()
      buildRunitSourcePackage()
      let script = prepareScript()
      for patch in runitSourcePatches(staticInit = true):
        check patch in script
      check "-static" notin script
    finally:
      resetConfigurable(RunitStaticInitConfigKey)
    check not staticInitRequested()

  test "builds src/ and installs through the top-level Makefile":
    resetBuildActionRegistry()
    buildRunitSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @[RunitInstallTarget]:
        inc installs
        check action.argValues("vars").anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    let installRule = runitSourcePatches(staticInit = false)[^1]
    check "install -m 0755 $$(cat ../package/commands) $(DESTDIR)/usr/bin/" in
      installRule
    check "install -m 0644 man/*.8 $(DESTDIR)/usr/share/man/man8/" in
      installRule

  test "publishes the nine commands of the canonical interface":
    check executables("runitSource") == sorted(@RunitCommands)
    check executables("runit") == executables("runitSource")
    for artifact in registeredArtifacts("runitSource"):
      check artifact.packageName == "runitSource"
