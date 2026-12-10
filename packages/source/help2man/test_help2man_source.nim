## Interface and graph-shape tests for the help2man source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc configureScripts(): seq[string] =
  for action in registeredBuildActions():
    let text = action.call.arguments.mapIt(it.encodedValue).join(" ")
    if "/configure" in text and "--prefix=" in text:
      result.add(text)

suite "help2manSource source recipe":
  test "pins the GNU release tarball":
    let spec = registeredFetchSpec("help2manSource")
    check spec.url == Help2manSourceUrl
    check spec.url.startsWith("https://ftp.gnu.org/gnu/help2man/")
    check spec.hashHex == Help2manSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("help2manSource")
    check versions.len == 1
    check versions[0].version == Help2manVersion
    check versions[0].sourceRevision == "v" & Help2manVersion
    check versions[0].sourceUrl == Help2manSourceUrl
    check versions[0].sourceRepository == Help2manSourceRepository

  test "declares Perl for the build and for the installed script":
    check registeredAuthoredNativeBuildDeps("help2manSource") ==
      @Help2manNativeBuildDeps
    check registeredBuildDeps("help2manSource").len == 0
    check registeredRuntimeDeps("help2manSource") == @Help2manRuntimeDeps

  test "NLS is an option that defaults to off":
    check readConfigurable[bool]("package.help2manSource.nls") == false
    check help2manConfigureOptions() == @["--disable-nls"]
    check help2manConfigureOptions(nls = true) == @["--enable-nls"]

  test "configures with the selected NLS setting":
    resetBuildActionRegistry()
    buildHelp2manSourcePackage()
    let scripts = configureScripts()
    check scripts.len == 1
    check "--disable-nls" in scripts[0]
    check "--enable-nls" notin scripts[0]

  test "publishes the help2man executable":
    let artifacts = registeredArtifacts("help2manSource")
    check artifacts.mapIt(it.artifactName) == @["help2man"]
    check artifacts[0].packageName == "help2manSource"
    check artifacts[0].kind == dakExecutable
