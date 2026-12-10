## Contract tests for the GNU Aspell source recipe: the pinned release, the
## dependency interface, the configure flags each option produces and the
## published artifacts.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

proc configureText(): string =
  ## Every argument of the recipe's configure action, joined.
  resetBuildActionRegistry()
  buildAspellSourcePackage()
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      for arg in action.call.arguments:
        result.add(arg.encodedValue)
        result.add('\n')
  doAssert result.len > 0, "aspell configure action is missing"

suite "aspellSource source recipe":
  test "pins the GNU release tarball":
    let spec = registeredFetchSpec("aspellSource")
    check spec.url == AspellSourceUrl
    check spec.url == "https://ftp.gnu.org/gnu/aspell/aspell-0.60.8.3.tar.gz"
    check spec.hashHex == AspellSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("aspellSource")
    check versions.len == 1
    check versions[0].version == AspellVersion
    check versions[0].sourceRevision == "rel-0.60.8.3"
    check versions[0].sourceUrl == AspellSourceUrl
    check versions[0].sourceRepository == AspellSourceRepository

  test "declares perl and ncurses as Nixpkgs and Spack do":
    check registeredAuthoredNativeBuildDeps("aspellSource") ==
      @AspellNativeBuildDeps
    check registeredBuildDeps("aspellSource") == @AspellBuildDeps
    check registeredRuntimeDeps("aspellSource") == @AspellBuildDeps
    for tool in ["awk", "cmp", "diff", "perl >=5.32"]:
      check tool notin registeredBuildDeps("aspellSource")

  test "default options configure ncurses and messages":
    let text = configureText()
    for flag in aspellConfigureOptions(curses = true, nls = true):
      check flag in text
    check "--enable-pkglibdir=/usr/lib/aspell-0.60" in text
    check "--enable-pkgdatadir=/usr/lib/aspell-0.60" in text
    check "LIBS=-ltinfow" in text
    check "--disable-curses" notin text
    check "--disable-nls" notin text

  test "the options map to upstream's switches":
    let plain = aspellConfigureOptions(curses = false, nls = false)
    check "--disable-curses" in plain
    check "--disable-nls" in plain
    check "LIBS=-ltinfow" notin plain
    check aspellConfigureOptions(curses = true, nls = false)[^1] ==
      "--disable-nls"

  test "hides the C-only error constants from C++":
    let text = configureText()
    check AspellCxxGuardPatch in text
    check "src/interfaces/cc/aspell.h" in AspellCxxGuardPatch

  test "publishes the library and the checker":
    let artifacts = registeredArtifacts("aspellSource")
    check artifacts.len == 2
    check artifacts[0].artifactName == "libAspell"
    check artifacts[0].kind == dakLibrary
    check artifacts[1].artifactName == "aspell"
    check artifacts[1].kind == dakExecutable
