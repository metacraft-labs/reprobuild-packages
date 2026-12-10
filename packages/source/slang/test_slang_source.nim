## Contract tests for the S-Lang source recipe: the pinned release, the
## declared dependencies, and the configure and make arguments that keep the
## build from probing the build machine.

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
  buildSlangSourcePackage()
  registeredBuildActions()

proc configureScript(): string =
  for action in emitted():
    if action.commandStatsId == "autotools_package.configure":
      let argv = action.argByName("argv").encodedValues()
      if argv.len >= 3:
        return argv[2]
  raise newException(ValueError, "slang configure action is missing")

suite "slangSource source recipe":
  test "pins the upstream 2.3.3 release archive":
    let spec = registeredFetchSpec("slangSource")
    check spec.url == "https://www.jedsoft.org/releases/slang/slang-2.3.3.tar.bz2"
    check spec.hashHex ==
      "f9145054ae131973c61208ea82486d5dd10e3c5cdad23b7c4a0617743c8f5a18"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("slangSource")
    check versions.len == 1
    check versions[0].version == SlangVersion
    check versions[0].sourceUrl == SlangSourceUrl
    check versions[0].sourceRepository == SlangSourceRepository

  test "declares the complete dependency interface":
    check registeredAuthoredNativeBuildDeps("slangSource") ==
      @SlangNativeBuildDeps
    check registeredBuildDeps("slangSource") == @SlangBuildDeps
    check registeredRuntimeDeps("slangSource") == @SlangBuildDeps

  test "configure utilities are build-machine dependencies only":
    for tool in ["awk", "cmp", "diff"]:
      check tool in registeredAuthoredNativeBuildDeps("slangSource")
      check tool notin registeredBuildDeps("slangSource")
      check tool notin registeredRuntimeDeps("slangSource")

  test "links no terminal library and no Oniguruma":
    let deps = registeredBuildDeps("slangSource")
    for absent in ["ncurses", "readline", "oniguruma", "libiconv"]:
      check not deps.anyIt(it.startsWith(absent))

  test "publishes the library and slsh":
    let artifacts = registeredArtifacts("slangSource")
    check artifacts.mapIt(it.artifactName) == @["libslang", "slsh"]
    check artifacts[0].kind == dakLibrary
    check artifacts[1].kind == dakExecutable

suite "slangSource build arguments":
  test "configure gets every option, in order, in the source tree":
    let script = configureScript()
    var previous = -1
    for option in slangConfigureOptions():
      let position = script.find(option)
      check position > previous
      previous = position
    # In-source: no separate build directory is created and removed.
    check "rm -rf" notin script

  test "module directories are the dependency recipes' install mirrors":
    let options = slangConfigureOptions()
    for (flag, packageName, subdir) in [
        ("--with-pnginc=", "libpng", "include"),
        ("--with-pnglib=", "libpng", "lib"),
        ("--with-zinc=", "zlib", "include"),
        ("--with-zlib=", "zlib", "lib"),
        ("--with-pcreinc=", "pcre", "include"),
        ("--with-pcrelib=", "pcre", "lib")]:
      let dir = sourcePackageInstallPath(packageName, "usr", subdir)
      check slangDependencyDir(packageName, subdir) == dir
      check flag & dir in options
    # Never a bare `--with-png`, which would search host directories.
    for option in options:
      check not option.startsWith("--with-png=")
      check not option.startsWith("--with-z=")
      check not option.startsWith("--with-pcre=")

  test "every module directory belongs to a declared build dependency":
    for buildDep in SlangBuildDeps:
      let packageName = buildDep.split(' ')[0]
      check slangConfigureOptions().anyIt(
        it.endsWith(sourcePackageInstallPath(packageName, "usr", "lib")))

  test "the terminfo choice does not depend on the build machine":
    let script = configureScript()
    check "s|^TERMCAP=-ltermcap$|TERMCAP=|" in script
    check "--with-terminfo=default" in script
    check SlangTerminfoDir == "/usr/share/terminfo"

  test "make compiles in the catalog's terminfo directory, serially":
    var builds = 0
    for action in emitted():
      if action.call.packageName != "make":
        continue
      let vars = action.argByName("vars").encodedValues()
      check ("MAKEFLAGS", "-j1") in action.env
      if action.argByName("targets").encodedValues().len == 0:
        inc builds
        check "MISC_TERMINFO_DIRS=/usr/share/terminfo" in vars
    check builds == 1

  test "configure's module RPATH is cleared for the compile and the install":
    var makes = 0
    for action in emitted():
      if action.call.packageName == "make":
        inc makes
        check "RPATH=" in action.argByName("vars").encodedValues()
    # The compile and the install both run with the cleared RPATH.
    check makes == 2

  test "ln is taken from PATH":
    check "sed -i 's|/bin/ln -sf|ln -sf|' src/src/Makefile.in" in
      @SlangSourcePatches
