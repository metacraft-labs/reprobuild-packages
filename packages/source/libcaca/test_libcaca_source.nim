## Interface and graph-shape tests for the libcaca source recipe.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc configureScript(): string =
  resetBuildActionRegistry()
  buildLibcacaSourcePackage()
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      for argument in action.call.arguments:
        if argument.name == "argv":
          let argv = argument.encodedValue.split('\x1f')
          if argv.len >= 3:
            return argv[2]
  raise newException(ValueError, "libcaca configure action is missing")

suite "libcacaSource source recipe":
  test "pins the upstream release asset":
    let spec = registeredFetchSpec("libcacaSource")
    check spec.url == LibcacaSourceUrl
    check spec.url.startsWith(LibcacaSourceRepository &
      "/releases/download/v" & LibcacaVersion & "/")
    check spec.hashHex == LibcacaSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("libcacaSource")
    check versions.len == 1
    check versions[0].version == LibcacaVersion
    check versions[0].sourceRevision == "v" & LibcacaVersion
    check versions[0].sourceUrl == LibcacaSourceUrl
    check versions[0].sourceRepository == LibcacaSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("libcacaSource") ==
      @LibcacaNativeBuildDeps
    check registeredBuildDeps("libcacaSource") == @LibcacaBuildDeps
    check registeredRuntimeDeps("libcacaSource") == @LibcacaBuildDeps
    for tool in ["awk", "cmp", "diff", "git"]:
      check tool notin registeredBuildDeps("libcacaSource")
      check tool notin registeredRuntimeDeps("libcacaSource")

  test "applies the two vendored upstream fixes before configure, in order":
    let expected = [
      ("Prevent undefined behaviour in overflow check", "+++ b/caca/canvas.c",
       "+    if (width != 0 && height > INT_MAX / width)"),
      ("Redefine _caca_alloc2d in src/common-image.c",
       "+++ b/src/common-image.c",
       "+static void *_caca_alloc2d(size_t width, size_t height, size_t elem_size)"),
    ]
    let script = configureScript()
    var previous = -1
    for i, patch in LibcacaPatches:
      let path = currentSourcePath.parentDir / patch
      require fileExists(path)
      let text = readFile(path)
      check expected[i][0] in text
      check expected[i][1] in text
      check expected[i][2] in text
      let command = libcacaPatchCommand(patch)
      check "GIT_CEILING_DIRECTORIES" in command
      # A configure rerun over the already patched tree skips the patch.
      check "git apply -p1 --reverse --check ../" & patch & " 2>/dev/null || " in
        command
      let at = script.find(command)
      check at > previous
      check at < script.find("/configure ")
      previous = at

  test "passes the terminal-only feature set to configure in order":
    let script = configureScript()
    var previous = script.find("/configure ")
    check previous >= 0
    for flag in LibcacaConfigureOptions:
      let position = script.find(" " & flag)
      check position > previous
      previous = position
    for flag in ["--enable-x11", "--enable-gl", "--enable-imlib2",
                 "--enable-cxx", "--enable-python", "--enable-ruby"]:
      check flag notin script

  test "publishes the library and its programs":
    let artifacts = registeredArtifacts("libcacaSource")
    check artifacts.mapIt(it.artifactName) ==
      @["libcaca"] & @LibcacaExecutables
    check artifacts[0].kind == dakLibrary
    for artifact in artifacts[1 .. ^1]:
      check artifact.kind == dakExecutable
    for artifact in artifacts:
      check artifact.packageName == "libcacaSource"
