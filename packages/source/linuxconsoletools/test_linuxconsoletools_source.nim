## Interface and graph-shape tests for the linuxconsoletools source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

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

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

proc configureScript(): string =
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      return action.argByName("argv").encodedValues().join(" ")
  raise newException(ValueError, "no configure action")

suite "linuxconsoletoolsSource source recipe":
  test "pins the SourceForge release tarball":
    let spec = registeredFetchSpec("linuxconsoletoolsSource")
    check spec.url == LinuxconsoletoolsSourceUrl
    check spec.url ==
      "https://downloads.sourceforge.net/project/linuxconsole/" &
        "linuxconsoletools-1.8.1.tar.bz2"
    check spec.hashHex == LinuxconsoletoolsSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("linuxconsoletoolsSource")
    check versions.len == 1
    check versions[0].version == LinuxconsoletoolsVersion
    check versions[0].sourceRevision == "release-1.8.1"
    check versions[0].sourceUrl == LinuxconsoletoolsSourceUrl
    check versions[0].sourceRepository == LinuxconsoletoolsSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("linuxconsoletoolsSource") ==
      @LinuxconsoletoolsNativeBuildDeps
    # No SDL and no pkg-config: the one SDL tool is not built.
    check registeredBuildDeps("linuxconsoletoolsSource").len == 0
    check registeredRuntimeDeps("linuxconsoletoolsSource").len == 0

  test "builds every tool but ffmvforce, and the man pages of exactly those":
    check "ffmvforce" notin LinuxconsoletoolsPrograms
    check "ffmvforce.1" notin LinuxconsoletoolsManPages
    check LinuxconsoletoolsPrograms.len == 9
    check LinuxconsoletoolsManPages.len == LinuxconsoletoolsPrograms.len
    for program in LinuxconsoletoolsPrograms:
      check (program & ".1") in LinuxconsoletoolsManPages
    check ("PROGRAMS=" & LinuxconsoletoolsPrograms.join(" ")) in
      LinuxconsoletoolsMakeVars
    check ("MANPAGES=" & LinuxconsoletoolsManPages.join(" ")) in
      LinuxconsoletoolsMakeVars

  test "drives the upstream Makefile with one set of variables for both steps":
    resetBuildActionRegistry()
    buildLinuxconsoletoolsSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      # PREFIX is embedded at build time (jscal-store, jscal-restore) and
      # at install time (udev rules), so both steps must see the same one.
      for value in LinuxconsoletoolsMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "installs the udev helper and rules under the prefix":
    resetBuildActionRegistry()
    buildLinuxconsoletoolsSourcePackage()
    check LinuxconsoletoolsUdevDirPatch in configureScript()
    check "$(DESTDIR)$(PREFIX)/lib/udev" in LinuxconsoletoolsUdevDirPatch

  test "publishes the compiled tools":
    let artifacts = registeredArtifacts("linuxconsoletoolsSource")
    check artifacts.mapIt(it.artifactName) == @["inputattach", "jstest",
      "jscal", "evdev-joystick", "fftest", "ffset", "ffcfstress"]
    for artifact in artifacts:
      check artifact.packageName == "linuxconsoletoolsSource"
      check artifact.kind == dakExecutable
