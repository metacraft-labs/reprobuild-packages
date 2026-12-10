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

const PatchDir = currentSourcePath().parentDir / "patches"

proc changedLines(patch: string; sign: char): seq[string] =
  ## The lines a patch adds (`+`) or removes (`-`), without the sign.
  for line in readFile(PatchDir / patch).splitLines():
    if line.len > 0 and line[0] == sign and not line.startsWith("+++") and
        not line.startsWith("---"):
      result.add(line[1 .. ^1])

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

  test "applies the upstream patches before configure":
    # The patch step runs first, in the recipe root, before configure.
    resetBuildActionRegistry()
    buildTinyproxySourcePackage()
    let script = configureAction().argValues("argv")[2]
    check script.startsWith("set -e; " & TinyproxyPatchCommand & "; ")
    # Every patch the command names is the recipe's own file, in order.
    let listed = TinyproxyPatchCommand.split(" for p in ")[1].split("; do ")[0]
    check listed.splitWhitespace() == TinyproxyPatches
    var onDisk: seq[string] = @[]
    for kind, path in walkDir(PatchDir):
      if kind == pcFile and path.endsWith(".patch"):
        onDisk.add(path.extractFilename)
    check onDisk.sorted() == TinyproxyPatches
    for patch in TinyproxyPatchSet:
      let text = readFile(PatchDir / patch.file)
      # The `From` line names the upstream commit, so a reader can compare
      # the file with `git show <commit>`.
      check text.startsWith("From " & patch.commit & " Mon Sep 17 00:00:00 2001\n")
      # Only a backport says it is one.
      check ("[Backported to 1.11.3:" in text) ==
        (patch.file in TinyproxyBackportedPatches)
      # Each patch changes C sources under src/ only, so configure is not
      # regenerated and no autotools are needed.
      for line in text.splitLines():
        if line.startsWith("diff --git "):
          let paths = line.splitWhitespace()[2 .. 3]
          check paths[0].startsWith("a/src/") and paths[0].endsWith(".c")
          check paths[1] == "b/" & paths[0][2 .. ^1]
    # git runs as a plain patch tool, never against an enclosing checkout.
    check "GIT_CEILING_DIRECTORIES=" in TinyproxyPatchCommand
    check "git" in TinyproxyNativeBuildDeps

  test "fixes CVE-2026-3945 and CVE-2026-125371 with upstream's commits":
    # The fix commits each CVE record names.
    check TinyproxyPatchSet.filterIt(it.cve == "CVE-2026-3945").mapIt(
      it.commit) == @["969852ccdb1d19d7ed302f0e1d324661be641e0a",
                      "bb7edc4778041b3bc8ad7fca448b67d98039cc7d"]
    check TinyproxyPatchSet.filterIt(it.cve == "CVE-2026-125371").mapIt(
      it.commit) == @["3991ac8f98c6a9f05b3265018b812dbf2ca92c28"]
    # The chunked-body reader refuses a negative size, then any size above
    # 0x0fffffff, before it adds the CRLF length to it.
    check "                if (chunklen < 0) goto ERROR_EXIT;" in
      changedLines(TinyproxyPatchSet[5].file, '+')
    check "                if (chunklen < 0) goto ERROR_EXIT;" in
      changedLines(TinyproxyPatchSet[6].file, '-')
    check "                if (chunklen < 0 || chunklen > 0x0fffffff) " &
      "goto ERROR_EXIT;" in changedLines(TinyproxyPatchSet[6].file, '+')
    # A hostname ACL entry goes through the hostspec matcher, which compares
    # whole names, instead of comparing the client name's last characters.
    check "        if (hostspec_match (string_addr, &acl->h) != 0) {" in
      changedLines(TinyproxyPatchSet[9].file, '+')
    check "            (string_addr + (test_length - match_length)," in
      changedLines(TinyproxyPatchSet[9].file, '-')
    # The CVE ids the header lists as fixed are the ones the patches carry.
    check TinyproxyPatchSet.filterIt(it.cve.len > 0).mapIt(it.cve).deduplicate() ==
      @["CVE-2026-31842", "CVE-2026-55202", "CVE-2026-54387", "CVE-2026-54388",
        "CVE-2026-3945", "CVE-2026-125371"]

  test "publishes the daemon the interface declares":
    let artifacts = registeredArtifacts("tinyproxySource")
    check artifacts.mapIt(it.artifactName) == @["tinyproxy"]
    check artifacts[0].kind == dakExecutable

    let declared = registeredArtifacts("tinyproxy")
    check declared.mapIt(it.artifactName) == @["tinyproxy"]
    check declared[0].kind == dakExecutable
