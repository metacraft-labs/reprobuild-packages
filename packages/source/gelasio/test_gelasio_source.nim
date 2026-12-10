## Contract tests for the Gelasio source recipe: the pinned TeX Live
## container, the installed faces and the Georgia alias that makes the
## substitution.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const
  AliasSnippet = staticRead(currentSourcePath().parentDir / GelasioFontconfigSnippet)
  LicenseText = staticRead(currentSourcePath().parentDir / "OFL.txt")

proc shellCommands(): seq[string] =
  resetDslPortShellStateForPackage("gelasioSource")
  buildGelasioSourcePackage()
  registeredShellActions("gelasioSource").mapIt(it.command)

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
    check commands.anyIt("fonts/opentype/sorkin/gelasio/*.otf" in it and
      "$out/" & GelasioFontDir in it)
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

  test "publishes the fonts collection":
    let artifacts = registeredArtifacts("gelasioSource")
    check artifacts.mapIt(it.artifactName) == @["fonts"]
    check artifacts[0].kind == dakFiles
