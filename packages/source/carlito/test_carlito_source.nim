## Contract tests for the Carlito source recipe: the pinned archive, the
## installed faces and the Calibri alias that makes the substitution.

import std/[algorithm, os, osproc, sequtils, strtabs, strutils, tempfiles,
  unittest]

import repro_project_dsl

import ./repro

const AliasSnippet = staticRead(currentSourcePath().parentDir / CarlitoFontconfigSnippet)

proc shellCommands(): seq[string] =
  resetDslPortShellStateForPackage("carlitoSource")
  buildCarlitoSourcePackage()
  registeredShellActions("carlitoSource").mapIt(it.command)

const BuiltMirror = currentSourcePath().parentDir / ".repro/output/install"
  ## The install mirror a `repro build` of this recipe leaves behind. The
  ## tests that read it skip when it is absent.

proc installedFiles(dir: string): seq[string] =
  for kind, path in walkDir(dir):
    if kind in {pcFile, pcLinkToFile}:
      result.add path.extractFilename
  result.sort()

proc fontconfigQuery(tool: string, args: openArray[string],
    withAliases: bool): string =
  ## Runs `tool` against a fontconfig that sees only the fonts of the built
  ## mirror and, when `withAliases`, the mirror's `etc/fonts/conf.d`.
  let dir = createTempDir("carlito-fontconfig-", "")
  defer: removeDir(dir)
  var conf = "<?xml version=\"1.0\"?>\n<fontconfig>\n" &
    "  <dir>" & BuiltMirror / "usr/share/fonts" & "</dir>\n" &
    "  <cachedir>" & dir / "cache" & "</cachedir>\n"
  if withAliases:
    conf.add "  <include>" & BuiltMirror / "etc/fonts/conf.d" & "</include>\n"
  conf.add "</fontconfig>\n"
  writeFile(dir / "fonts.conf", conf)
  let (output, exitCode) = execCmdEx(
    quoteShellCommand(@[findExe(tool)] & @args),
    env = newStringTable({"FONTCONFIG_FILE": dir / "fonts.conf"}))
  doAssert exitCode == 0, output
  output.strip()

suite "carlitoSource source recipe":
  test "pins the orig tarball of the upstream commit":
    let spec = registeredFetchSpec("carlitoSource")
    check spec.url == CarlitoSourceUrl
    check spec.hashHex == CarlitoSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("carlitoSource")
    check versions.len == 1
    check versions[0].version == CarlitoVersion
    check versions[0].sourceRevision == CarlitoUpstreamCommit
    check versions[0].sourceRepository == CarlitoSourceRepository

  test "copies the fonts and builds nothing":
    check registeredAuthoredNativeBuildDeps("carlitoSource") ==
      @CarlitoNativeBuildDeps
    check registeredBuildDeps("carlitoSource").len == 0
    check registeredRuntimeDeps("carlitoSource").len == 0
    let commands = shellCommands()
    for face in CarlitoFaces:
      check commands.anyIt("fonts/ttf/" & face in it and
        "$out/" & CarlitoFontDir in it)
    check commands.anyIt("OFL.txt" in it)

  test "enables the Calibri alias from etc/fonts/conf.d":
    let commands = shellCommands()
    check commands.anyIt("$extracted/../" & CarlitoFontconfigSnippet in it and
      "$out/share/fontconfig/conf.avail/" in it)
    check commands.anyIt("${OUT_MIRROR}/etc/fonts/conf.d/" &
      CarlitoFontconfigSnippet in it)
    check "<family>Calibri</family>" in AliasSnippet
    check "<accept>\n      <family>Carlito</family>" in AliasSnippet

  test "publishes the carlitoFonts collection":
    let artifacts = registeredArtifacts("carlitoSource")
    check artifacts.mapIt(it.artifactName) == @["carlitoFonts"]
    check artifacts[0].artifactName == CarlitoArtifact
    check artifacts[0].kind == dakFiles

  test "the built output installs exactly the listed faces (opt-in: needs a build)":
    if not dirExists(BuiltMirror / "usr" / CarlitoFontDir):
      skip()
    else:
      check installedFiles(BuiltMirror / "usr" / CarlitoFontDir) ==
        sorted(@CarlitoFaces)

  test "fc-match Calibri answers the built Carlito (opt-in: needs a build and fontconfig)":
    # With this recipe's fonts alone, `fc-match Calibri` answers Carlito
    # whether or not the alias is loaded, so the test also asks
    # `fc-pattern -c` for the substituted family list, which names Carlito
    # only through the alias.
    if findExe("fc-match").len == 0 or findExe("fc-pattern").len == 0 or
        not fileExists(BuiltMirror / "etc/fonts/conf.d" / CarlitoFontconfigSnippet):
      skip()
    else:
      let families = fontconfigQuery("fc-pattern",
        ["-c", "--format", "%{family}", "Calibri"], withAliases = true)
      check "Carlito" in families.split(',')
      let unaliased = fontconfigQuery("fc-pattern",
        ["-c", "--format", "%{family}", "Calibri"], withAliases = false)
      check "Carlito" notin unaliased.split(',')
      check fontconfigQuery("fc-match", ["--format", "%{file}", "Calibri"],
        withAliases = true) ==
          BuiltMirror / "usr" / CarlitoFontDir / "Carlito-Regular.ttf"

  test "leaves the face manifest the stage-copy publishes":
    # The standard provider's stage-copy takes the first regular file
    # at `$out/share/<artifact>` or `$out/<artifact>`.
    let commands = shellCommands()
    check commands[^1] == CarlitoFaceManifest
    check CarlitoFaceManifest.endsWith(" > $out/" & CarlitoArtifact)
    for face in CarlitoFaces:
      check " " & CarlitoFontDir & "/" & face & " " in
        CarlitoFaceManifest

  test "the built $out holds the manifest the stage-copy probes (opt-in: needs a build)":
    let builtOut = currentSourcePath().parentDir /
      ".repro/build/from-source-custom/carlitoSource"
    if not dirExists(builtOut):
      skip()
    else:
      check fileExists(builtOut / "share" / CarlitoArtifact) or
        fileExists(builtOut / CarlitoArtifact)
      if fileExists(builtOut / CarlitoArtifact):
        for line in readFile(builtOut / CarlitoArtifact).splitLines():
          if line.len > 0:
            check fileExists(builtOut / line)
