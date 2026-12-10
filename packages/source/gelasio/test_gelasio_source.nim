## Contract tests for the Gelasio source recipe: the pinned TeX Live
## container, the installed faces and the Georgia alias that makes the
## substitution.

import std/[algorithm, os, osproc, sequtils, strtabs, strutils, tempfiles,
  unittest]

import repro_project_dsl

import ./repro

const
  AliasSnippet = staticRead(currentSourcePath().parentDir / GelasioFontconfigSnippet)
  LicenseText = staticRead(currentSourcePath().parentDir / "OFL.txt")

proc shellCommands(): seq[string] =
  resetDslPortShellStateForPackage("gelasioSource")
  buildGelasioSourcePackage()
  registeredShellActions("gelasioSource").mapIt(it.command)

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
  let dir = createTempDir("gelasio-fontconfig-", "")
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

suite "gelasioSource source recipe":
  test "pins the frozen TeX Live 2025 container":
    let spec = registeredFetchSpec("gelasioSource")
    check spec.url == GelasioSourceUrl
    check "/historic/systems/texlive/2025/tlnet-final/" in spec.url
    check spec.hashHex == GelasioSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 0
    let versions = registeredVersions("gelasioSource")
    check versions.len == 1
    check versions[0].version == GelasioVersion
    check GelasioTexLiveRevision in versions[0].sourceRevision
    check versions[0].sourceRepository == GelasioSourceRepository

  test "copies the OTFs and builds nothing":
    check registeredAuthoredNativeBuildDeps("gelasioSource") ==
      @GelasioNativeBuildDeps
    check registeredBuildDeps("gelasioSource").len == 0
    check registeredRuntimeDeps("gelasioSource").len == 0
    check GelasioFaces.len == 8
    let commands = shellCommands()
    check GelasioCopyFaces in commands
    for face in GelasioFaces:
      check commands.anyIt(it.startsWith("cp ") and
        " " & GelasioArchiveDir & "/" & face & " " in it and
        it.endsWith(" $out/" & GelasioFontDir & "/"))
    check commands.allIt("*" notin it)
    check commands.anyIt("$extracted/../OFL.txt" in it)
    check "The Gelasio Project Authors" in LicenseText

  test "enables the Georgia alias from etc/fonts/conf.d":
    let commands = shellCommands()
    check commands.anyIt("$extracted/../" & GelasioFontconfigSnippet in it and
      "$out/share/fontconfig/conf.avail/" in it)
    check commands.anyIt("${OUT_MIRROR}/etc/fonts/conf.d/" &
      GelasioFontconfigSnippet in it)
    check "<family>Georgia</family>" in AliasSnippet
    check "<accept>\n      <family>Gelasio</family>" in AliasSnippet

  test "publishes the gelasioFonts collection":
    let artifacts = registeredArtifacts("gelasioSource")
    check artifacts.mapIt(it.artifactName) == @["gelasioFonts"]
    check artifacts[0].artifactName == GelasioArtifact
    check artifacts[0].kind == dakFiles

  test "the built output installs exactly the listed faces (opt-in: needs a build)":
    if not dirExists(BuiltMirror / "usr" / GelasioFontDir):
      skip()
    else:
      check installedFiles(BuiltMirror / "usr" / GelasioFontDir) ==
        sorted(@GelasioFaces)

  test "fc-match Georgia answers the built Gelasio (opt-in: needs a build and fontconfig)":
    # With this recipe's fonts alone, `fc-match Georgia` answers Gelasio
    # whether or not the alias is loaded, so the test also asks
    # `fc-pattern -c` for the substituted family list, which names Gelasio
    # only through the alias.
    if findExe("fc-match").len == 0 or findExe("fc-pattern").len == 0 or
        not fileExists(BuiltMirror / "etc/fonts/conf.d" / GelasioFontconfigSnippet):
      skip()
    else:
      let families = fontconfigQuery("fc-pattern",
        ["-c", "--format", "%{family}", "Georgia"], withAliases = true)
      check "Gelasio" in families.split(',')
      let unaliased = fontconfigQuery("fc-pattern",
        ["-c", "--format", "%{family}", "Georgia"], withAliases = false)
      check "Gelasio" notin unaliased.split(',')
      check fontconfigQuery("fc-match", ["--format", "%{file}", "Georgia"],
        withAliases = true) ==
          BuiltMirror / "usr" / GelasioFontDir / "Gelasio-Regular.otf"

  test "leaves the face manifest the stage-copy publishes":
    # The standard provider's stage-copy takes the first regular file
    # at `$out/share/<artifact>` or `$out/<artifact>`.
    let commands = shellCommands()
    check commands[^1] == GelasioFaceManifest
    check GelasioFaceManifest.endsWith(" > $out/" & GelasioArtifact)
    for face in GelasioFaces:
      check " " & GelasioFontDir & "/" & face & " " in
        GelasioFaceManifest

  test "the built $out holds the manifest the stage-copy probes (opt-in: needs a build)":
    let builtOut = currentSourcePath().parentDir /
      ".repro/build/from-source-custom/gelasioSource"
    if not dirExists(builtOut):
      skip()
    else:
      check fileExists(builtOut / "share" / GelasioArtifact) or
        fileExists(builtOut / GelasioArtifact)
      if fileExists(builtOut / GelasioArtifact):
        for line in readFile(builtOut / GelasioArtifact).splitLines():
          if line.len > 0:
            check fileExists(builtOut / line)
