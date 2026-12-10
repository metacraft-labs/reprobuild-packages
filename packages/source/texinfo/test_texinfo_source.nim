## Interface and graph-shape tests for the Texinfo source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc configureScripts(): seq[string] =
  for action in registeredBuildActions():
    let text = action.call.arguments.mapIt(it.encodedValue).join(" ")
    if "/configure" in text and "--prefix=" in text:
      result.add(text)

suite "texinfoSource source recipe":
  test "pins the GNU release tarball":
    let spec = registeredFetchSpec("texinfoSource")
    check spec.url == TexinfoSourceUrl
    check spec.url.startsWith("https://ftp.gnu.org/gnu/texinfo/")
    check spec.hashHex == TexinfoSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("texinfoSource")
    check versions.len == 1
    check versions[0].version == TexinfoVersion
    check versions[0].sourceRevision == "texinfo-" & TexinfoVersion
    check versions[0].sourceUrl == TexinfoSourceUrl
    check versions[0].sourceRepository == TexinfoSourceRepository

  test "declares Perl, ncurses and awk":
    check registeredAuthoredNativeBuildDeps("texinfoSource") ==
      @TexinfoNativeBuildDeps
    check registeredBuildDeps("texinfoSource") == @TexinfoBuildDeps
    check registeredRuntimeDeps("texinfoSource") == @TexinfoRuntimeDeps

  test "Perl XS is an option that defaults to off":
    check readConfigurable[bool]("package.texinfoSource.perlXs") == false
    check texinfoConfigureOptions() == @["--disable-perl-xs"]
    check texinfoConfigureOptions(perlXs = true) == @["--enable-perl-xs"]

  test "configures pure-Perl converters by default":
    resetBuildActionRegistry()
    buildTexinfoSourcePackage()
    let scripts = configureScripts()
    check scripts.len == 1
    check "--disable-perl-xs" in scripts[0]

  test "publishes the converters, install-info and the reader":
    let artifacts = registeredArtifacts("texinfoSource")
    check artifacts.mapIt(it.artifactName) == @TexinfoExecutables
    for artifact in artifacts:
      check artifact.packageName == "texinfoSource"
      check artifact.kind == dakExecutable
