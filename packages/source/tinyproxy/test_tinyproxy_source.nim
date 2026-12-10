## Interface and graph-shape tests for the tinyproxy source recipe.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/tinyproxy/repro as tinyproxyInterface

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

const OptionKeys = [
  TinyproxyDebugConfigKey,
  TinyproxyTransparentConfigKey,
  TinyproxyReverseConfigKey,
  TinyproxyFilterConfigKey,
  TinyproxyUpstreamConfigKey,
  TinyproxyXTinyproxyConfigKey,
]

suite "tinyproxySource source recipe":
  test "pins the upstream 1.11.3 release asset":
    let spec = registeredFetchSpec("tinyproxySource")
    check spec.url == TinyproxySourceUrl
    check spec.url.startsWith(TinyproxySourceRepository &
      "/releases/download/1.11.3/")
    check spec.hashHex == TinyproxySourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("tinyproxySource")
    check versions.len == 1
    check versions[0].version == TinyproxyVersion
    check versions[0].sourceRevision == TinyproxyVersion
    check versions[0].sourceUrl == TinyproxySourceUrl
    check versions[0].sourceRepository == TinyproxySourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("tinyproxySource") ==
      @TinyproxyNativeBuildDeps
    check registeredBuildDeps("tinyproxySource").len == 0
    check registeredRuntimeDeps("tinyproxySource").len == 0
    # The release tarball carries configure and the manual pages: no
    # autotools regeneration.
    for absent in ["autoconf", "automake", "libtool"]:
      check not registeredAuthoredNativeBuildDeps("tinyproxySource").anyIt(
        it.startsWith(absent))

  test "the options are registered with upstream's defaults":
    let keys = registeredConfigKeys()
    for key in OptionKeys:
      check key in keys
    check readConfigurable[bool](TinyproxyDebugConfigKey) == false
    for key in OptionKeys[1 .. ^1]:
      check readConfigurable[bool](key) == true
    check tinyproxyRequestedConfigureOptions() == tinyproxyConfigureOptions()

  test "each option renders its own configure switch":
    let defaults = tinyproxyConfigureOptions()
    check defaults == @TinyproxyBaseConfigureOptions & @[
      "--disable-debug", "--enable-transparent", "--enable-reverse",
      "--enable-filter", "--enable-upstream", "--enable-xtinyproxy"]
    check "--enable-debug" in tinyproxyConfigureOptions(debug = true)
    check "--disable-transparent" in
      tinyproxyConfigureOptions(transparent = false)
    check "--disable-reverse" in tinyproxyConfigureOptions(reverse = false)
    check "--disable-filter" in tinyproxyConfigureOptions(filter = false)
    check "--disable-upstream" in tinyproxyConfigureOptions(upstream = false)
    check "--disable-xtinyproxy" in
      tinyproxyConfigureOptions(xtinyproxy = false)

  test "configures out of tree with the default options":
    resetBuildActionRegistry()
    buildTinyproxySourcePackage()
    let script = configureAction().argValues("argv")[2]
    check script.endsWith("../src/configure --prefix=/usr " &
      tinyproxyConfigureOptions().join(" ") &
      " && : > .repro-configure.stamp")

  test "applies the upstream security fixes before configure":
    # The patch step runs first, in the recipe root, before configure.
    resetBuildActionRegistry()
    buildTinyproxySourcePackage()
    let script = configureAction().argValues("argv")[2]
    check script.startsWith("set -e; " & TinyproxyPatchCommand & "; ")
    # Every patch the command names is the recipe's own file, in order.
    let listed = TinyproxyPatchCommand.split(" for p in ")[1].split("; do ")[0]
    check listed.splitWhitespace() == @TinyproxyPatches
    let patchDir = currentSourcePath().parentDir / "patches"
    var onDisk: seq[string] = @[]
    for kind, path in walkDir(patchDir):
      if kind == pcFile and path.endsWith(".patch"):
        onDisk.add(path.extractFilename)
    check onDisk.sorted() == @TinyproxyPatches
    # Each patch changes the request parser only, so configure is not
    # regenerated and no autotools are needed.
    for name in TinyproxyPatches:
      let text = readFile(patchDir / name)
      check text.startsWith("From 0000000000000000000000000000000000000000 ")
      for line in text.splitLines():
        if line.startsWith("diff --git "):
          check line == "diff --git a/src/reqs.c b/src/reqs.c"
    # git runs as a plain patch tool, never against an enclosing checkout.
    check "GIT_CEILING_DIRECTORIES=" in TinyproxyPatchCommand
    check "git" in TinyproxyNativeBuildDeps

  test "publishes the daemon the interface declares":
    let artifacts = registeredArtifacts("tinyproxySource")
    check artifacts.mapIt(it.artifactName) == @["tinyproxy"]
    check artifacts[0].kind == dakExecutable

    let declared = registeredArtifacts("tinyproxy")
    check declared.mapIt(it.artifactName) == @["tinyproxy"]
    check declared[0].kind == dakExecutable
