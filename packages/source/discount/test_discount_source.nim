## Interface and graph-shape tests for the discount source recipe.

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
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildDiscountSourcePackage()
  registeredBuildActions()

proc configureScript(actions: seq[BuildActionDef]): string =
  for action in actions:
    if action.commandStatsId == "autotools_package.configure":
      let argv = action.argValues("argv")
      check argv.len >= 3
      return argv[^1]
  raise newException(ValueError, "configure action not found")

suite "discountSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("discountSource")
    check spec.url == DiscountSourceUrl
    check spec.url == "https://www.pell.portland.or.us/~orc/Code/discount/" &
      "discount-3.0.2.0.tar.bz2"
    check spec.hashHex == DiscountSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("discountSource")
    check versions.len == 1
    check versions[0].version == DiscountVersion
    check versions[0].sourceRevision == "v" & DiscountVersion
    check versions[0].sourceUrl == DiscountSourceUrl
    check versions[0].sourceRepository == DiscountSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("discountSource") ==
      @DiscountNativeBuildDeps
    check registeredBuildDeps("discountSource").len == 0
    check registeredRuntimeDeps("discountSource").len == 0

  test "configures in the source tree with nixpkgs' flags":
    let script = configureScript(buildActions())
    check "configure.sh --prefix=/usr" in script
    for option in DiscountConfigureOptions:
      check option in script
    # `configure.sh` reads `./configure.inc`: it runs inside the sources.
    check "cd src &&" in script

  test "edits the configure scripts before configuring":
    let script = configureScript(buildActions())
    check DiscountConfigurePath in script
    check DiscountDropGitProbe in script
    check script.find(DiscountConfigurePath) < script.find("configure.sh --")
    check script.find(DiscountDropGitProbe) < script.find("configure.sh --")

  test "keeps make install away from the host's ldconfig":
    check "--container" in configureScript(buildActions())

  test "installs the sample programs and man pages":
    var targets: seq[string] = @[]
    for action in buildActions():
      if action.call.packageName == "make" and
          action.call.executableName == "makeBin":
        targets.add(action.argValues("targets"))
    check DiscountInstallTarget in targets

  test "publishes the library and the commands":
    let artifacts = registeredArtifacts("discountSource")
    check artifacts.mapIt(it.artifactName) ==
      @["libMarkdown", "markdown", "mkd2html", "makepage"]
    check artifacts[0].kind == dakLibrary
    for artifact in artifacts[1 .. ^1]:
      check artifact.kind == dakExecutable
    for artifact in artifacts:
      check artifact.packageName == "discountSource"
