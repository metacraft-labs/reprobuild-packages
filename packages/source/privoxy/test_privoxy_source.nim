## Interface and graph-shape tests for the Privoxy source recipe.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/privoxy/repro as privoxyInterface

const PatchDir = currentSourcePath().parentDir / "patches"

proc changedLines(patch: string; sign: char): seq[string] =
  ## The lines a patch adds (`+`) or removes (`-`), without the sign.
  for line in readFile(PatchDir / patch).splitLines():
    if line.len > 0 and line[0] == sign and not line.startsWith("+++") and
        not line.startsWith("---"):
      result.add(line[1 .. ^1])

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

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

const OptionKeys = [
  PrivoxyHttpsInspectionConfigKey,
  PrivoxyCompressionConfigKey,
  PrivoxyExternalFiltersConfigKey,
]

suite "privoxySource source recipe":
  test "pins the upstream 4.2.0 source release":
    let spec = registeredFetchSpec("privoxySource")
    check spec.url == PrivoxySourceUrl
    check spec.url.endsWith(
      "/Sources/4.2.0%20%28stable%29/privoxy-4.2.0-stable-src.tar.gz")
    check spec.hashHex == PrivoxySourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("privoxySource")
    check versions.len == 1
    check versions[0].version == PrivoxyVersion
    check versions[0].sourceRevision == "v_4_2_0"
    check versions[0].sourceUrl == PrivoxySourceUrl
    check versions[0].sourceRepository == PrivoxySourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("privoxySource") ==
      @PrivoxyNativeBuildDeps
    check registeredBuildDeps("privoxySource") == @PrivoxyLibraryDeps
    check registeredRuntimeDeps("privoxySource") == @PrivoxyLibraryDeps

  test "the options are registered with Nixpkgs' flags as defaults":
    let keys = registeredConfigKeys()
    for key in OptionKeys:
      check key in keys
      check readConfigurable[bool](key) == true
    check privoxyRequestedConfigureOptions() == privoxyConfigureOptions()

  test "each option renders its own configure switch":
    check privoxyConfigureOptions() == @PrivoxyBaseConfigureOptions & @[
      "--with-openssl", "--enable-compression", "--enable-external-filters"]
    check "--without-openssl" in
      privoxyConfigureOptions(httpsInspection = false)
    check "--disable-compression" in
      privoxyConfigureOptions(compression = false)
    check "--disable-external-filters" in
      privoxyConfigureOptions(externalFilters = false)
    check "--without-brotli" in privoxyConfigureOptions()

  test "applies upstream's post-4.2.0 fixes before configure":
    # Every patch the command names is the recipe's own file, in order.
    let listed = PrivoxyPatchCommand.split(" for p in ")[1].split("; do ")[0]
    check listed.splitWhitespace() == PrivoxyPatches
    var onDisk: seq[string] = @[]
    for kind, path in walkDir(PatchDir):
      if kind == pcFile and path.endsWith(".patch"):
        onDisk.add(path.extractFilename)
    check onDisk.sorted() == PrivoxyPatches
    for patch in PrivoxyPatchSet:
      let text = readFile(PatchDir / patch.file)
      # The `From` line names the upstream commit, so a reader can compare
      # the file with `git show <commit>`.
      check text.startsWith("From " & patch.commit & " Mon Sep 17 00:00:00 2001\n")
      # The advisory recorded for a patch is the one its message names.
      if patch.advisory.len > 0:
        check (patch.advisory & ".") in text
      # C sources and headers at the top of the tree only, so the
      # regenerated configure does not depend on them.
      for line in text.splitLines():
        if line.startsWith("diff --git "):
          let paths = line.splitWhitespace()[2 .. 3]
          check paths[0].startsWith("a/")
          check paths[0].endsWith(".c") or paths[0].endsWith(".h")
          check '/' notin paths[0][2 .. ^1]
          check paths[1] == "b/" & paths[0][2 .. ^1]
    # git runs as a plain patch tool, never against an enclosing checkout,
    # and a repeated configure applies no patch twice.
    check "GIT_CEILING_DIRECTORIES=" in PrivoxyPatchCommand
    check "if [ ! -f \".repro-applied-$p\" ]; then " in PrivoxyPatchCommand
    check "git" in PrivoxyNativeBuildDeps

  test "fixes OVE-20260829-0001 and OVE-20261004-0001 with upstream's commits":
    check PrivoxyPatchSet.filterIt(it.advisory == "OVE-20260829-0001").mapIt(
      it.commit) == @["e8f6884f9750941d9af6f90ffff6f72158c6514e"]
    check PrivoxyPatchSet.filterIt(it.advisory == "OVE-20261004-0001").mapIt(
      it.commit) == @["5b06bd9062b002de4f8aca3ac712c3e42e76da23"]
    # A pcrs job stops at the submatch limit instead of writing past it.
    check "      if (submatches >= PCRS_MAX_SUBMATCHES)" in
      changedLines(PrivoxyPatchSet[0].file, '+')
    # The fix builds on the commit before it, which always sets `*length`.
    check PrivoxyPatchSet[1].commit == "81fbde2a6c7cbc383ab031f0273fc9d628b66e1c"
    check "   *length = 0;" in changedLines(PrivoxyPatchSet[1].file, '+')
    # parse_chunk_size() is given the bytes left in the buffer.
    check "      if (JB_ERR_OK != parse_chunk_size(p, *length, &chunksize))" in
      changedLines(PrivoxyPatchSet[2].file, '-')
    check "      if (JB_ERR_OK != parse_chunk_size(p, data_left, &chunksize))" in
      changedLines(PrivoxyPatchSet[2].file, '+')

  test "regenerates configure, then configures in the source tree":
    resetBuildActionRegistry()
    buildPrivoxySourcePackage()
    let script = configureAction().argValues("argv")[2]
    # The patches change no autotools input, but they go first.
    check script.startsWith("set -e; " & PrivoxyPatchCommand & "; " &
      PrivoxyAutogenCommand & "; ")
    check "mkdir -p src && cd src && " in script
    check script.endsWith("../src/configure --prefix=/usr " &
      privoxyConfigureOptions().join(" "))
    check "rm -rf" notin script

  test "builds without stripping and drops the staged log tree":
    resetBuildActionRegistry()
    buildPrivoxySourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argValues("vars")
      for value in PrivoxyMakeVars:
        check value in vars
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
    check builds == 1
    check installs == 1
    var cleanups = 0
    for action in registeredBuildActions():
      if action.id.startsWith("autotools-la-cleanup-privoxySource-"):
        inc cleanups
        check PrivoxyPostInstallCommand in action.argValues("argv")[2]
    check cleanups == 1

  test "publishes the daemon the interface declares":
    let artifacts = registeredArtifacts("privoxySource")
    check artifacts.mapIt(it.artifactName) == @["privoxy"]
    check artifacts[0].kind == dakExecutable

    let declared = registeredArtifacts("privoxy")
    check declared.mapIt(it.artifactName) == @["privoxy"]
    check declared[0].kind == dakExecutable
