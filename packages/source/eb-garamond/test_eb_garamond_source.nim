## Contract tests for the EB Garamond source recipe: the pinned TeX Live
## container, the OTFs it installs and the license shipped beside it.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const LicenseText = staticRead(currentSourcePath().parentDir / "OFL.txt")

proc shellCommands(): seq[string] =
  resetDslPortShellStateForPackage("ebGaramondSource")
  buildEbGaramondSourcePackage()
  registeredShellActions("ebGaramondSource").mapIt(it.command)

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
    check commands.anyIt("fonts/opentype/public/ebgaramond/*.otf" in it and
      "$out/" & EbGaramondFontDir in it)

  test "ships the OFL":
    let commands = shellCommands()
    check commands.anyIt("$extracted/../OFL.txt" in it)
    check "The EB Garamond Project Authors" in LicenseText
    check "SIL Open Font License, Version 1.1" in LicenseText

  test "publishes the fonts collection":
    let artifacts = registeredArtifacts("ebGaramondSource")
    check artifacts.mapIt(it.artifactName) == @["fonts"]
    check artifacts[0].kind == dakFiles
