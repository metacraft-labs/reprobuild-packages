## Interface and build-step tests for the yash source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("yashSource")
  buildYashSourcePackage()
  registeredShellActions("yashSource").mapIt(it.command)

suite "yashSource source recipe":
  test "pins the release asset":
    let spec = registeredFetchSpec("yashSource")
    check spec.url == YashSourceUrl
    check spec.url == "https://github.com/magicant/yash/releases/download/" &
      YashVersion & "/yash-" & YashVersion & ".tar.xz"
    check spec.hashHex == YashSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("yashSource")
    check versions.len == 1
    check versions[0].version == YashVersion
    check versions[0].sourceRevision == YashVersion
    check versions[0].sourceUrl == YashSourceUrl
    check versions[0].sourceRepository == YashSourceRepository

  test "builds with gcc and make against ncurses":
    check registeredAuthoredNativeBuildDeps("yashSource") ==
      @YashNativeBuildDeps
    check registeredBuildDeps("yashSource") == @YashBuildDeps
    check registeredRuntimeDeps("yashSource") == @YashRuntimeDeps

  test "configures for the catalog's split terminfo library":
    let commands = buildCommands()
    check YashConfigure in commands
    check YashConfigure.contains(" --prefix=/usr ")
    check YashConfigure.contains(" --with-term-lib=tinfow ")
    check YashConfigure.contains(" CC=gcc ")
    check YashConfigure.contains("CFLAGS=\"-O1 -g -ffile-prefix-map=$PWD=.\"")
    # Line editing, catalogs and manuals stay at upstream's defaults.
    check not YashConfigure.contains("--disable-")

  test "builds a copy of the source and installs through DESTDIR":
    let commands = buildCommands()
    check commands[0] == "rm -rf " & YashBuildDir & " " & YashStageDir &
      " && mkdir -p " & YashBuildDir & " && cp -a $extracted/. " &
      YashBuildDir & "/"
    let configureAt = commands.find(YashConfigure)
    let makeAt = commands.find("cd " & YashBuildDir & " && make")
    let installAt = commands.find("cd " & YashBuildDir &
      " && make install DESTDIR=" & YashStageDir)
    check configureAt > 0
    check makeAt > configureAt
    check installAt > makeAt
    check commands.anyIt(it == "cp -a " & YashStageDir & "/usr/. $out/ && " &
      "rm -rf " & YashStageDir & " " & YashBuildDir)
    check commands.allIt("cd $extracted" notin it)

  test "checks the data files, the manual and the shell":
    let commands = buildCommands()
    check commands.anyIt(it ==
      "test -f $out/share/yash/initialization/default && " &
      "test -f $out/share/man/man1/yash.1")
    check commands[^1] == "$out/bin/yash -c 'echo yash-ok'"
    let artifacts = registeredArtifacts("yashSource")
    check artifacts.mapIt(it.artifactName) == @["yash"]
    check artifacts[0].kind == dakExecutable
