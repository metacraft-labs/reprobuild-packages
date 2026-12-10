## Contract tests for the btrbk source recipe.
##
## btrbk is a Perl script, so the recipe compiles nothing: it runs
## upstream's install targets. What has to hold is that it pins the
## release tarball, never reaches the man-page targets (they need
## asciidoctor, which the catalog does not have), declares the two runtime
## dependencies every run needs, and claims no compiler.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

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

suite "btrbkSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("btrbkSource")
    check spec.packageName == "btrbkSource"
    check spec.url == BtrbkSourceUrl
    check spec.url ==
      "https://digint.ch/download/btrbk/releases/btrbk-0.32.7.tar.xz"
    check spec.hashHex == BtrbkSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The tarball wraps its tree in `btrbk-0.32.7/`.
    check spec.extractStrip == 1

    let versions = registeredVersions("btrbkSource")
    check versions.len == 1
    check versions[0].version == BtrbkVersion
    check versions[0].sourceRevision == "v" & BtrbkVersion
    check versions[0].sourceUrl == BtrbkSourceUrl
    check versions[0].sourceRepository == BtrbkSourceRepository

  test "declares the install tools, the runtime pair and no compiler":
    check registeredAuthoredNativeBuildDeps("btrbkSource") ==
      @BtrbkNativeBuildDeps
    check registeredBuildDeps("btrbkSource").len == 0
    check registeredRuntimeDeps("btrbkSource") == @BtrbkRuntimeDeps
    for dep in registeredNativeBuildDeps("btrbkSource"):
      for absent in ["gcc", "clang", "cargo", "go ", "asciidoctor"]:
        check not dep.startsWith(absent)

  test "the Makefile patch skips the man pages and nothing else":
    let patch = btrbkMakefilePatch()
    check ".DEFAULT_GOAL := repro_build" in patch
    for target in BtrbkInstallTargets:
      check (" " & target) in patch
    check "install-man" notin patch
    check " man" notin patch
    # Upstream's own `install` minus `install-man`, nothing added.
    check BtrbkInstallTargets.len == 7
    check patch.startsWith("grep -q '^repro_install:' ./src/Makefile || ")

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildBtrbkSourcePackage()
    var builds, installs, configures = 0
    for action in registeredBuildActions():
      if action.commandStatsId == "autotools_package.configure":
        inc configures
        let script = action.argByName("argv").encodedValues().join(" ")
        check btrbkMakefilePatch() in script
        check "./src/configure" notin script
      if action.call.packageName != "make":
        continue
      let vars = action.argByName("vars").encodedValues()
      for value in BtrbkMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        # The default goal, which the patch turns into a no-op.
        inc builds
      elif targets == @["repro_install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check configures == 1
    check builds == 1
    check installs == 1

  test "publishes the btrbk command":
    let artifacts = registeredArtifacts("btrbkSource")
    check artifacts.mapIt(it.artifactName) == @["btrbk"]
    check artifacts[0].packageName == "btrbkSource"
    check artifacts[0].kind == dakExecutable
