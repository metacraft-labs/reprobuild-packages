## Interface and build-step tests for the Oils source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("oilsSource")
  buildOilsSourcePackage()
  registeredShellActions("oilsSource").mapIt(it.command)

suite "oilsSource source recipe":
  test "pins the upstream C++ tarball":
    let spec = registeredFetchSpec("oilsSource")
    check spec.url == OilsSourceUrl
    check spec.url ==
      "https://oils.pub/download/oils-for-unix-" & OilsVersion & ".tar.gz"
    check spec.hashHex == OilsSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("oilsSource")
    check versions.len == 1
    check versions[0].version == OilsVersion
    check versions[0].sourceRevision == OilsVersion
    check versions[0].sourceUrl == OilsSourceUrl
    check versions[0].sourceRepository == OilsSourceRepository

  test "builds with gcc against readline and runs on readline":
    check registeredAuthoredNativeBuildDeps("oilsSource") ==
      @OilsNativeBuildDeps
    check registeredBuildDeps("oilsSource") == @OilsBuildDeps
    check registeredRuntimeDeps("oilsSource") == @OilsRuntimeDeps

  test "the readline configurable is registered and defaults to on":
    check OilsReadlineConfigKey in registeredConfigKeys()
    check readConfigurable[bool](OilsReadlineConfigKey)
    check oilsReadlineRequested()

  test "configure insists on readline by default":
    let commands = buildCommands()
    let configure = oilsConfigureCommand(readline = true)
    check configure in commands
    check configure.contains(" --with-readline")
    check not configure.contains("--without-readline")
    check not configure.contains("--readline=")
    check configure.contains(" --prefix=/usr")
    check configure.contains(" --cxx-for-configure=gcc")
    check configure.contains(" --without-systemtap-sdt")

  test "turning readline off builds without it":
    setConfigurable[bool](OilsReadlineConfigKey, false)
    try:
      check not oilsReadlineRequested()
      let commands = buildCommands()
      check oilsConfigureCommand(readline = false) in commands
      check commands.allIt(" --with-readline" notin it)
    finally:
      resetConfigurable(OilsReadlineConfigKey)
    check oilsReadlineRequested()

  test "builds a copy of the source and installs through DESTDIR":
    let commands = buildCommands()
    check commands[0] == "rm -rf " & OilsBuildDir & " " & OilsStageDir &
      " && mkdir -p " & OilsBuildDir & " && cp -a $extracted/. " &
      OilsBuildDir & "/"
    let compile = commands.filterIt("_build/oils.sh" in it)
    check compile.len == 1
    check compile[0].endsWith("sh _build/oils.sh --cxx g++")
    check compile[0].contains("CXXFLAGS=\"-ffile-prefix-map=$PWD=.\"")
    check OilsBinary.startsWith("_bin/g++-opt-sh/")
    check commands.anyIt(it == "cd " & OilsBuildDir & " && DESTDIR=" &
      OilsStageDir & " sh ./install " & OilsBinary)
    check commands.anyIt(it == "cp -a " & OilsStageDir & "/usr/. $out/ && " &
      "rm -rf " & OilsStageDir & " " & OilsBuildDir)
    # Nothing writes into the extracted source.
    check commands.allIt("cd $extracted" notin it)

  test "checks the links, the man page and both shells":
    let commands = buildCommands()
    check commands.anyIt(it == "test -L $out/bin/osh && " &
      "test -L $out/bin/ysh && test -f $out/share/man/man1/osh.1")
    check commands[^1] ==
      "$out/bin/osh -c 'echo osh-ok' && $out/bin/ysh -c 'echo ysh-ok'"
    let artifacts = registeredArtifacts("oilsSource")
    check artifacts.mapIt(it.artifactName) == @["oils-for-unix"]
    check artifacts[0].kind == dakExecutable
