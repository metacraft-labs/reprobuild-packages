## Contract tests for the most source recipe: the pinned release, the S-Lang
## dependency, and the configure and make arguments that keep the build off
## the build machine's directories.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../source_recipe_paths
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

proc emitted(): seq[BuildActionDef] =
  resetBuildActionRegistry()
  buildMostSourcePackage()
  registeredBuildActions()

proc configureScript(): string =
  for action in emitted():
    if action.commandStatsId == "autotools_package.configure":
      let argv = action.argByName("argv").encodedValues()
      if argv.len >= 3:
        return argv[2]
  raise newException(ValueError, "most configure action is missing")

suite "mostSource source recipe":
  test "pins the upstream 5.2.0 release archive":
    let spec = registeredFetchSpec("mostSource")
    check spec.url == "https://www.jedsoft.org/releases/most/most-5.2.0.tar.gz"
    check spec.hashHex ==
      "9455aeb8f826fa8385c850dc22bf0f22cf9069b3c3423fba4bf2c6f6226d9903"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("mostSource")
    check versions.len == 1
    check versions[0].version == MostVersion
    check versions[0].sourceRevision == "v5.2.0"
    check versions[0].sourceRepository == MostSourceRepository

  test "declares the complete dependency interface":
    check registeredAuthoredNativeBuildDeps("mostSource") == @MostNativeBuildDeps
    check registeredBuildDeps("mostSource") == @MostBuildDeps
    check registeredRuntimeDeps("mostSource") == @MostBuildDeps

  test "configure utilities are build-machine dependencies only":
    for tool in ["awk", "cmp", "diff"]:
      check tool in registeredAuthoredNativeBuildDeps("mostSource")
      check tool notin registeredBuildDeps("mostSource")
      check tool notin registeredRuntimeDeps("mostSource")

  test "publishes the pager":
    let artifacts = registeredArtifacts("mostSource")
    check artifacts.mapIt(it.artifactName) == @["most"]
    check artifacts[0].kind == dakExecutable

suite "mostSource build arguments":
  test "configure gets every option, in order, in the source tree":
    let script = configureScript()
    var previous = -1
    for option in mostConfigureOptions():
      let position = script.find(option)
      check position > previous
      previous = position
    check "rm -rf" notin script

  test "S-Lang comes from the slang recipe's install mirror":
    let options = mostConfigureOptions()
    check "--with-slanginc=" &
      sourcePackageInstallPath("slang", "usr", "include") in options
    check "--with-slanglib=" &
      sourcePackageInstallPath("slang", "usr", "lib") in options
    for option in options:
      check not option.startsWith("--with-slang=")

  test "the terminfo choice does not depend on the build machine":
    check "s|^TERMCAP=-ltermcap$|TERMCAP=|" in configureScript()

  test "install does not exec strip":
    check "$(INSTALL) -s" notin MostSourcePatches[^1].split('|')[2]
    check configureScript().contains(
      "s|$(INSTALL) -s $(OBJDIR)/most|$(INSTALL) $(OBJDIR)/most|")

  test "configure's S-Lang rpath is cleared for the compile and the install":
    var makes = 0
    for action in emitted():
      if action.call.packageName == "make":
        inc makes
        check "RPATH=" in action.argByName("vars").encodedValues()
    check makes == 2
