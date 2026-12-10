## Contract tests for the Libertinus source recipe: the pinned release
## archive and the OTF and TTF faces it installs.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc shellCommands(): seq[string] =
  resetDslPortShellStateForPackage("libertinusSource")
  buildLibertinusSourcePackage()
  registeredShellActions("libertinusSource").mapIt(it.command)

const BuiltMirror = currentSourcePath().parentDir / ".repro/output/install"
  ## The install mirror a `repro build` of this recipe leaves behind. The
  ## tests that read it skip when it is absent.

proc installedFiles(dir: string): seq[string] =
  for kind, path in walkDir(dir):
    if kind in {pcFile, pcLinkToFile}:
      result.add path.extractFilename
  result.sort()

suite "libertinusSource source recipe":
  test "pins the upstream release archive":
    let spec = registeredFetchSpec("libertinusSource")
    check spec.url == LibertinusSourceUrl
    check spec.url.startsWith(LibertinusSourceRepository &
      "/releases/download/v" & LibertinusVersion & "/")
    check spec.hashHex == LibertinusSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("libertinusSource")
    check versions.len == 1
    check versions[0].version == LibertinusVersion
    check versions[0].sourceRepository == LibertinusSourceRepository

  test "installs both the OTF and the TTF faces":
    check registeredAuthoredNativeBuildDeps("libertinusSource") ==
      @LibertinusNativeBuildDeps
    check registeredBuildDeps("libertinusSource").len == 0
    check registeredRuntimeDeps("libertinusSource").len == 0
    check LibertinusFaces.len == 14
    let commands = shellCommands()
    check LibertinusCopyOtf in commands
    check LibertinusCopyTtf in commands
    for face in LibertinusFaces:
      check commands.anyIt(it.startsWith("cp ") and
        " " & LibertinusArchiveOtfDir & "/" & face & ".otf " in it and
        it.endsWith(" $out/" & LibertinusOpentypeDir & "/"))
      check commands.anyIt(it.startsWith("cp ") and
        " " & LibertinusArchiveTtfDir & "/" & face & ".ttf " in it and
        it.endsWith(" $out/" & LibertinusTruetypeDir & "/"))
    check commands.allIt("*" notin it)
    check commands.anyIt("OFL.txt" in it)
    check commands.allIt("WOFF2" notin it)

  test "publishes the libertinusFonts collection":
    let artifacts = registeredArtifacts("libertinusSource")
    check artifacts.mapIt(it.artifactName) == @["libertinusFonts"]
    check artifacts[0].artifactName == LibertinusArtifact
    check artifacts[0].kind == dakFiles

  test "the built output installs exactly the listed faces (opt-in: needs a build)":
    if not dirExists(BuiltMirror / "usr" / LibertinusOpentypeDir):
      skip()
    else:
      check installedFiles(BuiltMirror / "usr" / LibertinusOpentypeDir) ==
        sorted(LibertinusFaces.mapIt(it & ".otf"))
      check installedFiles(BuiltMirror / "usr" / LibertinusTruetypeDir) ==
        sorted(LibertinusFaces.mapIt(it & ".ttf"))

  test "leaves the face manifest the stage-copy publishes":
    # The standard provider's stage-copy takes the first regular file
    # at `$out/share/<artifact>` or `$out/<artifact>`.
    let commands = shellCommands()
    check commands[^1] == LibertinusFaceManifest
    check LibertinusFaceManifest.endsWith(" > $out/" & LibertinusArtifact)
    for face in LibertinusFaces:
      check " " & LibertinusOpentypeDir & "/" & face & ".otf" & " " in
        LibertinusFaceManifest
    for face in LibertinusFaces:
      check " " & LibertinusTruetypeDir & "/" & face & ".ttf" & " " in
        LibertinusFaceManifest

  test "the built $out holds the manifest the stage-copy probes (opt-in: needs a build)":
    let builtOut = currentSourcePath().parentDir /
      ".repro/build/from-source-custom/libertinusSource"
    if not dirExists(builtOut):
      skip()
    else:
      check fileExists(builtOut / "share" / LibertinusArtifact) or
        fileExists(builtOut / LibertinusArtifact)
      if fileExists(builtOut / LibertinusArtifact):
        for line in readFile(builtOut / LibertinusArtifact).splitLines():
          if line.len > 0:
            check fileExists(builtOut / line)
