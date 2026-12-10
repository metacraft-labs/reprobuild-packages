## Contract tests for the pbzip2 source recipe.
##
## They check the release pin, the dependency on the catalog's bzip2, the
## make invocations and the commands the recipe publishes. They do not
## replace a real from-source build.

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

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "pbzip2Source source recipe":
  test "pins the upstream 1.1.13 release archive":
    let versions = registeredVersions("pbzip2Source")
    check versions.len == 1
    check versions[0].version == Pbzip2Version
    check versions[0].sourceRevision == "1.1.13"
    check versions[0].sourceUrl == Pbzip2SourceUrl
    check versions[0].sourceRepository == Pbzip2SourceRepository

    let fetch = registeredFetchSpec("pbzip2Source")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://launchpad.net/pbzip2/1.1/1.1.13/+download/pbzip2-1.1.13.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "8fd13eaaa266f7ee91f85c1ea97c86d9c9cc985969db9059cdebcb1e1b7bdbe6"
    check fetch.extractStrip == 1

  test "builds and runs against the catalog's bzip2":
    check registeredBuildDeps("pbzip2Source") == @Pbzip2LibraryDeps
    check registeredRuntimeDeps("pbzip2Source") == @Pbzip2LibraryDeps
    let nativeDeps = registeredAuthoredNativeBuildDeps("pbzip2Source")
    for tool in ["gcc >=11", "make >=4", "gzip", "sed", "ln"]:
      check tool in nativeDeps
    resetBuildActionRegistry()
    buildPbzip2SourcePackage()
    for id in ["autotools-make-build-pbzip2Source-build",
               "autotools-make-install-pbzip2Source-build"]:
      check "bzip2" in actionById(id).toolIdentityRefs

  test "drives the upstream Makefile without overriding its flags":
    resetBuildActionRegistry()
    buildPbzip2SourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argValues("vars")
      check "PREFIX=/usr" in vars
      # A command-line CXXFLAGS or LDFLAGS would drop the Makefile's
      # `-pthread` and 64-bit file offset flags.
      check not vars.anyIt(it.startsWith("CXXFLAGS=") or
        it.startsWith("LDFLAGS="))
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "spaces the PRIuMAX format macros before the copy into the build tree":
    resetBuildActionRegistry()
    buildPbzip2SourcePackage()
    var script = ""
    for action in registeredBuildActions():
      let argv = action.argValues("argv")
      if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
          "cp -aL src/. build/" in argv[2]:
        script = argv[2]
    check Pbzip2PriumaxFix in script
    check script.find(Pbzip2PriumaxFix) < script.find("cp -aL src/. build/")

  test "publishes pbzip2 and its two mode links":
    let artifacts = registeredArtifacts("pbzip2Source")
    check artifacts.mapIt(it.artifactName) == @Pbzip2Commands
    for artifact in artifacts:
      check artifact.packageName == "pbzip2Source"
      check artifact.kind == dakExecutable
