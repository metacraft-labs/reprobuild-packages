## Interface and graph-shape tests for the Moon-Buggy source recipe.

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

proc configureScript(): string =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

suite "moonBuggySource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("moonBuggySource")
    check spec.url == MoonBuggySourceUrl
    check spec.url.endsWith("/moon-buggy-1.1.0.tar.gz")
    check spec.hashHex == MoonBuggySourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("moonBuggySource")
    check versions.len == 1
    check versions[0].version == MoonBuggyVersion
    check versions[0].sourceUrl == MoonBuggySourceUrl
    check versions[0].sourceRepository == MoonBuggySourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("moonBuggySource") ==
      @MoonBuggyNativeBuildDeps
    check registeredBuildDeps("moonBuggySource") == @MoonBuggyBuildDeps
    check registeredRuntimeDeps("moonBuggySource") == @MoonBuggyBuildDeps

  test "patches the install rules, then configures for wide-character ncurses":
    resetBuildActionRegistry()
    buildMoonBuggySourcePackage()
    let script = configureScript()
    check script.startsWith(
      "set -e; " & MoonBuggySourcePatches.join("; ") & "; ")
    check script.endsWith("../src/configure --prefix=/usr " &
      MoonBuggyConfigureOptions.join(" ") & " && : > .repro-configure.stamp")
    check "--with-curses-libs=-lncursesw" in MoonBuggyConfigureOptions
    check "LIBS=-ltinfow" in MoonBuggyConfigureOptions
    # No setgid install: the score file stays per user.
    check "--with-setgid" notin script

  test "the source patch removes only the score-file install steps":
    check MoonBuggySourcePatches.len == 1
    let patch = MoonBuggySourcePatches[0]
    check patch.startsWith("sed -i ")
    check patch.endsWith(" ./src/Makefile.in")
    check "/mkinstalldirs.*scoredir/d" in patch
    check "/moon-buggy -c$/d" in patch

  test "builds and installs without the Texinfo manual":
    resetBuildActionRegistry()
    buildMoonBuggySourcePackage()
    let build = actionById("autotools-make-build-moonBuggySource-build")
    check build.argValues("targets").len == 0
    check "INFO_DEPS=" in build.argValues("vars")
    let install = actionById("autotools-make-install-moonBuggySource-build")
    check install.argValues("targets") == @["install"]
    let vars = install.argValues("vars")
    check "INFO_DEPS=" in vars
    check vars.anyIt(it.startsWith("DESTDIR="))

  test "publishes the game":
    let artifacts = registeredArtifacts("moonBuggySource")
    check artifacts.mapIt(it.artifactName) == @["moon-buggy"]
    check artifacts[0].packageName == "moonBuggySource"
    check artifacts[0].kind == dakExecutable
