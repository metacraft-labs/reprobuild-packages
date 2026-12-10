## Contract tests for the sl source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/sl/repro as slInterface

proc configureScript(): string =
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      for arg in action.call.arguments:
        if arg.name == "argv":
          let argv = arg.encodedValue.split('\x1f')
          if argv.len >= 3:
            return argv[2]
  raise newException(ValueError, "sl configure action is missing")

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "slSource source recipe":
  test "pins Debian's copy of the 5.02 tag archive":
    let spec = registeredFetchSpec("slSource")
    check spec.kind == dfkTarball
    check spec.url == SlSourceUrl
    check spec.url ==
      "https://deb.debian.org/debian/pool/main/s/sl/sl_5.02.orig.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == SlSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("slSource")
    check versions.len == 1
    check versions[0].version == SlVersion
    check versions[0].sourceRevision == SlTag
    check versions[0].sourceUrl == SlSourceUrl
    check versions[0].sourceRepository == SlRepository

  test "builds with make against the catalog's ncurses":
    check registeredAuthoredNativeBuildDeps("slSource") == @SlNativeBuildDeps
    check registeredBuildDeps("slSource") == @["ncurses"]
    check registeredRuntimeDeps("slSource") == @["ncurses"]

  test "adjusts upstream's Makefile before copying it":
    resetBuildActionRegistry()
    buildSlSourcePackage()
    let script = configureScript()
    # The plain Makefile is copied, not configured.
    check "src/configure" notin script
    let copyAt = script.find("cp -aL")
    check copyAt >= 0
    # Both adjustments run before the copy into the build directory.
    let linkAt = script.find(SlLinkPatch)
    let ruleAt = script.find(SlInstallRulePatch)
    check linkAt >= 0
    check ruleAt > linkAt
    check copyAt > ruleAt
    check "-lncursesw -ltinfow" in SlLinkPatch
    check SlInstallRulePatch.startsWith("grep -q '^repro_install:'")
    check "/usr/share/man/ja/man1/sl.1" in SlInstallRulePatch

  test "builds the default target and installs through the added rule":
    resetBuildActionRegistry()
    buildSlSourcePackage()
    var targets: seq[seq[string]]
    for action in makeActions():
      for arg in action.call.arguments:
        if arg.name == "targets":
          targets.add(if arg.encodedValue.len > 0:
            arg.encodedValue.split('\x1f') else: @[])
    check targets.len == 2
    check targets.anyIt(it.len == 0)
    check targets.anyIt(it == @["repro_install"])

  test "publishes the sl command the interface declares":
    let artifacts = registeredArtifacts("slSource")
    check artifacts.mapIt(it.artifactName) == @["sl"]
    check artifacts[0].kind == dakExecutable

    discard slInterface.sl
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "sl":
        found = true
        check pkg.executables.mapIt(it.exportName) == @["sl"]
        check pkg.libraries.len == 0
    check found
