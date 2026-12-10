## Interface and graph-shape tests for the lowdown source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name:
      if arg.encodedValue.len == 0:
        return @[]
      return arg.encodedValue.split('\x1f')
  @[]

proc buildActions(): seq[BuildActionDef] =
  ## Builds the package again for the configurables as currently set. The
  ## target exports are reset too, or the second build's targets collide
  ## with the first one's.
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildLowdownSourcePackage()
  registeredBuildActions()

proc configureScript(actions: seq[BuildActionDef]): string =
  for action in actions:
    if action.commandStatsId == "autotools_package.configure":
      let argv = action.argValues("argv")
      check argv.len >= 3
      return argv[^1]
  raise newException(ValueError, "configure action not found")

suite "lowdownSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("lowdownSource")
    check spec.url == LowdownSourceUrl
    check spec.url ==
      "https://kristaps.bsd.lv/lowdown/snapshots/lowdown-3.2.1.tar.gz"
    check spec.hashHex == LowdownSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("lowdownSource")
    check versions.len == 1
    check versions[0].version == LowdownVersion
    check versions[0].sourceRevision == "VERSION_3_2_1"
    check versions[0].sourceUrl == LowdownSourceUrl
    check versions[0].sourceRepository == LowdownSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("lowdownSource") ==
      @LowdownNativeBuildDeps
    check registeredBuildDeps("lowdownSource").len == 0
    check registeredRuntimeDeps("lowdownSource").len == 0
    # The Makefile is translated for GNU make; no BSD make is needed.
    for dep in registeredAuthoredNativeBuildDeps("lowdownSource"):
      check not dep.startsWith("bmake")

  test "configures in the source tree with nixpkgs' arguments":
    let script = configureScript(buildActions())
    check "cd src &&" in script
    check "configure PREFIX=/usr" in script
    check "MANDIR=/usr/share/man" in script
    check "--prefix" notin script

  test "edits the Makefile and configure.local before configuring":
    let script = configureScript(buildActions())
    let configureAt = script.find("configure PREFIX=")
    for patch in [LowdownGnuMakeConditionals, LowdownBundledMd5,
        lowdownInstallTargetPatch(true, false)]:
      check patch in script
      check script.find(patch) < configureAt

  test "the configurables mirror nixpkgs' defaults":
    let keys = registeredConfigKeys()
    check LowdownSharedConfigKey in keys
    check LowdownStaticConfigKey in keys
    check readConfigurable[bool](LowdownSharedConfigKey)
    check not readConfigurable[bool](LowdownStaticConfigKey)

  test "the install target runs the selected upstream install targets":
    check lowdownInstallTargets(true, false) == @["install", "install_shared"]
    check lowdownInstallTargets(false, true) == @["install", "install_static"]
    check lowdownInstallTargets(true, true) ==
      @["install", "install_shared", "install_static"]
    check lowdownInstallTargets(false, false) == @["install"]
    check lowdownInstallTargetPatch(true, false) ==
      "printf '\\n.PHONY: install_selected\\ninstall_selected: install " &
      "install_shared\\n' >> src/Makefile"

    var targets: seq[string] = @[]
    for action in buildActions():
      if action.call.packageName == "make" and
          action.call.executableName == "makeBin":
        targets.add(action.argValues("targets"))
    check LowdownInstallTarget in targets

  test "turning the static library on reaches the install target":
    setConfigurable[bool](LowdownStaticConfigKey, true)
    try:
      let script = configureScript(buildActions())
      check lowdownInstallTargetPatch(true, true) in script
    finally:
      resetConfigurable(LowdownStaticConfigKey)
    check lowdownInstallTargetPatch(true, false) in
      configureScript(buildActions())

  test "publishes the library and the commands":
    discard buildActions()
    let artifacts = registeredArtifacts("lowdownSource")
    check artifacts.mapIt(it.artifactName) ==
      @["libLowdown", "lowdown", "lowdown-diff"]
    check artifacts[0].kind == dakLibrary
    for artifact in artifacts[1 .. ^1]:
      check artifact.kind == dakExecutable
    for artifact in artifacts:
      check artifact.packageName == "lowdownSource"

  test "the library is harvested only when one is installed":
    check lowdownLibraryArtifacts(true, false) == @["libLowdown"]
    check lowdownLibraryArtifacts(false, true) == @["libLowdown"]
    check lowdownLibraryArtifacts(false, false).len == 0
