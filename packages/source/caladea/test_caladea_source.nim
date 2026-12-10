## Contract tests for the Caladea source recipe: the pinned archive, the
## installed faces and the Cambria alias that makes the substitution.

import std/[algorithm, os, osproc, sequtils, strtabs, strutils, tempfiles,
  unittest]

import repro_project_dsl

import ./repro

const AliasSnippet = staticRead(currentSourcePath().parentDir / CaladeaFontconfigSnippet)

proc shellCommands(): seq[string] =
  resetDslPortShellStateForPackage("caladeaSource")
  buildCaladeaSourcePackage()
  registeredShellActions("caladeaSource").mapIt(it.command)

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
  let dir = createTempDir("caladea-fontconfig-", "")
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

suite "caladeaSource source recipe":
  test "pins the orig tarball of the upstream commit":
    let spec = registeredFetchSpec("caladeaSource")
    check spec.url == CaladeaSourceUrl
    check spec.hashHex == CaladeaSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("caladeaSource")
    check versions.len == 1
    check versions[0].version == CaladeaVersion
    check versions[0].sourceRevision == CaladeaUpstreamCommit
    check versions[0].sourceRepository == CaladeaSourceRepository

  test "copies the fonts and builds nothing":
    check registeredAuthoredNativeBuildDeps("caladeaSource") ==
      @CaladeaNativeBuildDeps
    check registeredBuildDeps("caladeaSource").len == 0
    check registeredRuntimeDeps("caladeaSource").len == 0
    let commands = shellCommands()
    for face in CaladeaFaces:
      check commands.anyIt("fonts/ttf/" & face in it and
        "$out/" & CaladeaFontDir in it)
    check commands.anyIt("OFL.txt" in it)

  test "enables the Cambria alias from etc/fonts/conf.d":
    let commands = shellCommands()
    check commands.anyIt("$extracted/../" & CaladeaFontconfigSnippet in it and
      "$out/share/fontconfig/conf.avail/" in it)
    check commands.anyIt("${OUT_MIRROR}/etc/fonts/conf.d/" &
      CaladeaFontconfigSnippet in it)
    check "<family>Cambria</family>" in AliasSnippet
    check "<accept>\n      <family>Caladea</family>" in AliasSnippet

  test "publishes the caladeaFonts collection":
    let artifacts = registeredArtifacts("caladeaSource")
    check artifacts.mapIt(it.artifactName) == @["caladeaFonts"]
    check artifacts[0].artifactName == CaladeaArtifact
    check artifacts[0].kind == dakFiles

  test "the built output installs exactly the listed faces (opt-in: needs a build)":
    if not dirExists(BuiltMirror / "usr" / CaladeaFontDir):
      skip()
    else:
      check installedFiles(BuiltMirror / "usr" / CaladeaFontDir) ==
        sorted(@CaladeaFaces)

  test "fc-match Cambria answers the built Caladea (opt-in: needs a build and fontconfig)":
    # With this recipe's fonts alone, `fc-match Cambria` answers Caladea
    # whether or not the alias is loaded, so the test also asks
    # `fc-pattern -c` for the substituted family list, which names Caladea
    # only through the alias.
    if findExe("fc-match").len == 0 or findExe("fc-pattern").len == 0 or
        not fileExists(BuiltMirror / "etc/fonts/conf.d" / CaladeaFontconfigSnippet):
      skip()
    else:
      let families = fontconfigQuery("fc-pattern",
        ["-c", "--format", "%{family}", "Cambria"], withAliases = true)
      check "Caladea" in families.split(',')
      let unaliased = fontconfigQuery("fc-pattern",
        ["-c", "--format", "%{family}", "Cambria"], withAliases = false)
      check "Caladea" notin unaliased.split(',')
      check fontconfigQuery("fc-match", ["--format", "%{file}", "Cambria"],
        withAliases = true) ==
          BuiltMirror / "usr" / CaladeaFontDir / "Caladea-Regular.ttf"

  test "leaves the face manifest the stage-copy publishes":
    # The standard provider's stage-copy takes the first regular file
    # at `$out/share/<artifact>` or `$out/<artifact>`.
    let commands = shellCommands()
    check commands[^1] == CaladeaFaceManifest
    check CaladeaFaceManifest.endsWith(" > $out/" & CaladeaArtifact)
    for face in CaladeaFaces:
      check " " & CaladeaFontDir & "/" & face & " " in
        CaladeaFaceManifest

  test "the built $out holds the manifest the stage-copy probes (opt-in: needs a build)":
    let builtOut = currentSourcePath().parentDir /
      ".repro/build/from-source-custom/caladeaSource"
    if not dirExists(builtOut):
      skip()
    else:
      check fileExists(builtOut / "share" / CaladeaArtifact) or
        fileExists(builtOut / CaladeaArtifact)
      if fileExists(builtOut / CaladeaArtifact):
        for line in readFile(builtOut / CaladeaArtifact).splitLines():
          if line.len > 0:
            check fileExists(builtOut / line)
