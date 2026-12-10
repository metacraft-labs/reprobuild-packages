## Contract tests for the moreutils source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name:
      if arg.encodedValue.len > 0:
        return arg.encodedValue.split('\x1f')
      return @[]

proc makeVar(name: string): seq[string] =
  ## The words of one `NAME=...` make assignment the recipe passes.
  for value in MoreutilsMakeVars:
    if value.startsWith(name & "="):
      return value[name.len + 1 .. ^1].splitWhitespace()
  raise newException(ValueError, "no make variable " & name)

suite "moreutilsSource source recipe":
  test "pins the 0.70 source by Debian's published digest":
    let spec = registeredFetchSpec("moreutilsSource")
    check spec.kind == dfkTarball
    check spec.url == MoreutilsSourceUrl
    check spec.url.endsWith("/moreutils_0.70.orig.tar.xz")
    check spec.hashAlg == dshaSha256
    check spec.hashHex == MoreutilsSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("moreutilsSource")
    check versions.len == 1
    check versions[0].version == MoreutilsVersion
    check versions[0].sourceRevision == "0.70"
    check versions[0].sourceRepository == MoreutilsSourceRepository

  test "leaves the parallel command to GNU parallel":
    # moreutils ships its own `parallel`; GNU parallel owns the name here.
    check makeVar("BINS") == @MoreutilsCommands
    check "parallel" notin makeVar("BINS")
    check "parallel.1" notin makeVar("MANS")

  test "builds no DocBook manual pages":
    # Only the pod2man pages of the Perl commands, and never the `.noop`
    # value that makes upstream's install target sleep for an hour.
    let mans = makeVar("MANS")
    check mans == MoreutilsPerlScripts.mapIt(it & ".1")
    check ".noop" notin mans
    let deps = registeredNativeBuildDeps("moreutilsSource")
    for absent in ["docbook", "libxslt", "xsltproc", "libxml2"]:
      check not deps.anyIt(it.startsWith(absent))

  test "declares the build tools and the Perl runtime":
    check registeredAuthoredNativeBuildDeps("moreutilsSource") ==
      @MoreutilsNativeBuildDeps
    check registeredRuntimeDeps("moreutilsSource") == @["perl >=5.32"]
    for script in MoreutilsPerlScripts:
      check MoreutilsSourcePatches[0].contains(script)

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildMoreutilsSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      if action.call.packageName != "make":
        continue
      let vars = action.argValues("vars")
      for value in MoreutilsMakeVars:
        check value in vars
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes the staple commands":
    let artifacts = registeredArtifacts("moreutilsSource")
    check artifacts.mapIt(it.artifactName) ==
      @["sponge", "ts", "vipe", "chronic", "ifne", "pee"]
    for artifact in artifacts:
      check artifact.kind == dakExecutable
