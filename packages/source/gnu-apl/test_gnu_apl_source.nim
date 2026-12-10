## Contract tests for the GNU APL source recipe.
##
## They check the release pin, the `configure` options that keep optional
## and unused libraries out, the build-date repair, and the command the
## recipe publishes. They do not replace a real from-source build.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc actionById(id: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.id == id:
      return action
  raise newException(ValueError, "action not found: " & id)

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

const ExpectedBuildDatePatch = """sed -i -e 's/apl_BUILD_DATE=  *\$(/apl_BUILD_DATE=$(/' -e 's/-d "\$SOURCE_DATE_EPOCH"/-d "@$SOURCE_DATE_EPOCH"/' src/configure && grep -q 'apl_BUILD_DATE=\$($' src/configure && grep -q -- '-d "@\$SOURCE_DATE_EPOCH"' src/configure"""

suite "gnuAplSource source recipe":
  test "pins the upstream 2.0 release archive and its digest":
    let versions = registeredVersions("gnuAplSource")
    check versions.len == 1
    check versions[0].version == GnuAplVersion
    check versions[0].sourceRevision == "2.0"
    check versions[0].sourceUrl == GnuAplSourceUrl
    check versions[0].sourceRepository == GnuAplSourceRepository

    let fetch = registeredFetchSpec("gnuAplSource")
    check fetch.kind == dfkTarball
    check fetch.url == "https://ftp.gnu.org/gnu/apl/apl-2.0.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "24bbb744fce47e62837234a053bdeecee51b9ea61c82c79f7cc191bc6a54c0a1"
    check fetch.extractStrip == 1

  test "needs only a C++ compiler and make":
    check registeredBuildDeps("gnuAplSource").len == 0
    check registeredRuntimeDeps("gnuAplSource").len == 0
    let nativeDeps = registeredAuthoredNativeBuildDeps("gnuAplSource")
    for tool in ["gcc >=11", "make >=4", "gzip"]:
      check tool in nativeDeps
    for tool in ["autoconf", "automake", "libtool", "readline", "ncurses"]:
      check not nativeDeps.anyIt(it.startsWith(tool))

  test "configures in the source tree without optional libraries":
    resetBuildActionRegistry()
    buildGnuAplSourcePackage()
    let script = configureAction().argValues("argv")[2]
    check "cd src && " in script
    check script.endsWith("../src/configure --prefix=/usr " &
      GnuAplConfigureOptions.join(" "))
    for probe in ["ac_cv_lib_tinfo_tparm=no", "ac_cv_lib_ncurses_setupterm=no",
                  "--without-pcre", "--without-x"]:
      check probe in GnuAplConfigureOptions

  test "repairs the build date before configure runs":
    check GnuAplBuildDatePatch == ExpectedBuildDatePatch
    resetBuildActionRegistry()
    buildGnuAplSourcePackage()
    let script = configureAction().argValues("argv")[2]
    check script.startsWith("set -e; " & GnuAplBuildDatePatch & "; ")
    for action in [configureAction(),
                   actionById("autotools-make-build-gnuAplSource-src"),
                   actionById("autotools-make-install-gnuAplSource-src")]:
      check ("SOURCE_DATE_EPOCH", "0") in action.env

  test "publishes the apl command":
    let artifacts = registeredArtifacts("gnuAplSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gnuAplSource"
    check artifacts[0].artifactName == "apl"
    check artifacts[0].kind == dakExecutable
