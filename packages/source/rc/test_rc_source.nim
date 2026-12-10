## Interface and build-step tests for the rc source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("rcSource")
  buildRcSourcePackage()
  registeredShellActions("rcSource").mapIt(it.command)

suite "rcSource source recipe":
  test "pins the original 1.7.4 release tarball":
    let spec = registeredFetchSpec("rcSource")
    check spec.url == RcSourceUrl
    check spec.url.startsWith("https://snapshot.debian.org/archive/debian/")
    check spec.url.endsWith("/rc_" & RcVersion & ".orig.tar.gz")
    check spec.hashHex == RcSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("rcSource")
    check versions.len == 1
    check versions[0].version == RcVersion
    check versions[0].sourceRevision == "v" & RcVersion
    check versions[0].sourceUrl == RcSourceUrl
    check versions[0].sourceRepository == RcSourceRepository

  test "builds with gcc and make against readline and ncurses":
    check registeredAuthoredNativeBuildDeps("rcSource") == @RcNativeBuildDeps
    check registeredBuildDeps("rcSource") == @RcBuildDeps
    check registeredRuntimeDeps("rcSource") == @RcRuntimeDeps

  test "both configurables are registered and default to on":
    check RcReadlineConfigKey in registeredConfigKeys()
    check RcHistoryConfigKey in registeredConfigKeys()
    check rcReadlineRequested()
    check rcHistoryRequested()

  test "configures readline, history, a fixed path and C17 by default":
    let commands = buildCommands()
    let configure = rcConfigureCommand(readline = true, history = true)
    check configure in commands
    check configure.contains(" --prefix=/usr ")
    check configure.contains(" --with-edit=readline")
    check configure.contains(" --with-history")
    check configure.contains(
      " '--enable-def-path=\"/usr/local/bin\",\"/usr/bin\",\"/bin\",\".\"'")
    check configure.endsWith(" CFLAGS='-O2 -std=gnu17'")

  test "adjusts the build copy before configure and pins the date after":
    let commands = buildCommands()
    check commands[0] == "rm -rf " & RcBuildDir & " " & RcStageDir &
      " && mkdir -p " & RcBuildDir & " && cp -a $extracted/. " &
      RcBuildDir & "/"
    let probeAt = commands.find(RcTinfoProbe)
    let hookAt = commands.find(RcHistoryInstallFix)
    let configureAt = commands.find(rcConfigureCommand(true, true))
    let dateAt = commands.find(RcPinReleaseDate)
    let makeAt = commands.find("cd " & RcBuildDir & " && make")
    check probeAt > 0
    check hookAt > 0
    check configureAt > probeAt
    check configureAt > hookAt
    check dateAt > configureAt
    check makeAt > dateAt
    check RcTinfoProbe.endsWith("sed -i 's/-ltinfo\\b/-ltinfow/g' configure")
    check RcHistoryInstallFix.contains(
      "s|$(bindir)/|$(DESTDIR)$(bindir)/|g' Makefile.in")
    check RcPinReleaseDate.contains(
      "#define RELDATE \"" & RcReleaseDate & "\"")
    check commands.allIt("cd $extracted" notin it)

  test "installs through DESTDIR and checks the history commands":
    let commands = buildCommands()
    check commands.anyIt(it == "cd " & RcBuildDir &
      " && make install DESTDIR=" & RcStageDir)
    check commands.anyIt(it == "cp -a " & RcStageDir & "/usr/. $out/ && " &
      "rm -rf " & RcStageDir & " " & RcBuildDir)
    check "test -f $out/share/man/man1/rc.1" in commands
    check commands.anyIt(it == "test -x '$out/bin/-' && " &
      "test -x '$out/bin/--' && test -x '$out/bin/-p' && " &
      "test -x '$out/bin/--p'")
    check commands[^1] == "$out/bin/rc -c 'echo rc-ok'"
    let artifacts = registeredArtifacts("rcSource")
    check artifacts.mapIt(it.artifactName) == @["rc"]
    check artifacts[0].kind == dakExecutable

  test "turning the options off drops line editing and history":
    setConfigurable[bool](RcReadlineConfigKey, false)
    setConfigurable[bool](RcHistoryConfigKey, false)
    try:
      let commands = buildCommands()
      let configure = rcConfigureCommand(readline = false, history = false)
      check configure in commands
      check configure.contains(" --with-edit=null")
      check not configure.contains("--with-history")
      check commands.allIt("$out/bin/--p" notin it)
    finally:
      resetConfigurable(RcReadlineConfigKey)
      resetConfigurable(RcHistoryConfigKey)
    check rcReadlineRequested()
    check rcHistoryRequested()
