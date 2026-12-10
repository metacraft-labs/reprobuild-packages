## Contract tests for the EB Garamond source recipe: the pinned TeX Live
## container, the OTFs it installs and the license shipped beside it.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const LicenseText = staticRead(currentSourcePath().parentDir / "OFL.txt")

proc shellCommands(): seq[string] =
  resetDslPortShellStateForPackage("ebGaramondSource")
  buildEbGaramondSourcePackage()
  registeredShellActions("ebGaramondSource").mapIt(it.command)

const BuiltMirror = currentSourcePath().parentDir / ".repro/output/install"
  ## The install mirror a `repro build` of this recipe leaves behind. The
  ## tests that read it skip when it is absent.

proc installedFiles(dir: string): seq[string] =
  for kind, path in walkDir(dir):
    if kind in {pcFile, pcLinkToFile}:
      result.add path.extractFilename
  result.sort()

suite "ebGaramondSource source recipe":
  test "pins the frozen TeX Live 2025 container":
    let spec = registeredFetchSpec("ebGaramondSource")
    check spec.url == EbGaramondSourceUrl
    check "/historic/systems/texlive/2025/tlnet-final/" in spec.url
    check spec.hashHex == EbGaramondSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 0
    let versions = registeredVersions("ebGaramondSource")
    check versions.len == 1
    check versions[0].version == EbGaramondVersion
    check EbGaramondTexLiveRevision in versions[0].sourceRevision

  test "copies the OTFs and builds nothing":
    check registeredAuthoredNativeBuildDeps("ebGaramondSource") ==
      @EbGaramondNativeBuildDeps
    check registeredBuildDeps("ebGaramondSource").len == 0
    check registeredRuntimeDeps("ebGaramondSource").len == 0
    check EbGaramondFaces.len == 11
    let commands = shellCommands()
    check EbGaramondCopyFaces in commands
    for face in EbGaramondFaces:
      check commands.anyIt(it.startsWith("cp ") and
        " " & EbGaramondArchiveDir & "/" & face & " " in it and
        it.endsWith(" $out/" & EbGaramondFontDir & "/"))
    check commands.allIt("*" notin it)

  test "ships the OFL":
    let commands = shellCommands()
    check commands.anyIt("$extracted/../OFL.txt" in it)
    check "The EB Garamond Project Authors" in LicenseText
    check "SIL Open Font License, Version 1.1" in LicenseText

  test "publishes the ebGaramondFonts collection":
    let artifacts = registeredArtifacts("ebGaramondSource")
    check artifacts.mapIt(it.artifactName) == @["ebGaramondFonts"]
    check artifacts[0].artifactName == EbGaramondArtifact
    check artifacts[0].kind == dakFiles

  test "the built output installs exactly the listed faces (opt-in: needs a build)":
    if not dirExists(BuiltMirror / "usr" / EbGaramondFontDir):
      skip()
    else:
      check installedFiles(BuiltMirror / "usr" / EbGaramondFontDir) ==
        sorted(@EbGaramondFaces)

  test "leaves the face manifest the stage-copy publishes":
    # The standard provider's stage-copy takes the first regular file
    # at `$out/share/<artifact>` or `$out/<artifact>`.
    let commands = shellCommands()
    check commands[^1] == EbGaramondFaceManifest
    check EbGaramondFaceManifest.endsWith(" > $out/" & EbGaramondArtifact)
    for face in EbGaramondFaces:
      check " " & EbGaramondFontDir & "/" & face & " " in
        EbGaramondFaceManifest

  test "the built $out holds the manifest the stage-copy probes (opt-in: needs a build)":
    let builtOut = currentSourcePath().parentDir /
      ".repro/build/from-source-custom/ebGaramondSource"
    if not dirExists(builtOut):
      skip()
    else:
      check fileExists(builtOut / "share" / EbGaramondArtifact) or
        fileExists(builtOut / EbGaramondArtifact)
      if fileExists(builtOut / EbGaramondArtifact):
        for line in readFile(builtOut / EbGaramondArtifact).splitLines():
          if line.len > 0:
            check fileExists(builtOut / line)
