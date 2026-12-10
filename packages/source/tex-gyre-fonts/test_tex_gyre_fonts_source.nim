## Contract tests for the TeX Gyre source recipe: the pinned GUST zip, its
## unpacking with `unzip`, and the license shipped beside the recipe.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const LicenseText = staticRead(currentSourcePath().parentDir / TexGyreLicense)

proc shellCommands(): seq[string] =
  resetDslPortShellStateForPackage("texGyreFontsSource")
  buildTexGyreFontsSourcePackage()
  registeredShellActions("texGyreFontsSource").mapIt(it.command)

const BuiltMirror = currentSourcePath().parentDir / ".repro/output/install"
  ## The install mirror a `repro build` of this recipe leaves behind. The
  ## tests that read it skip when it is absent.

proc installedFiles(dir: string): seq[string] =
  for kind, path in walkDir(dir):
    if kind in {pcFile, pcLinkToFile}:
      result.add path.extractFilename
  result.sort()

suite "texGyreFontsSource source recipe":
  test "pins the GUST release zip as a verified file":
    let spec = registeredFetchSpec("texGyreFontsSource")
    check spec.url == TexGyreSourceUrl
    check spec.url.startsWith(TexGyreSourceRepository & "/whole/")
    check "2_609" in spec.url
    check spec.hashHex == TexGyreSourceHash
    check spec.hashAlg == dshaSha256
    # The fetch engine's extractor is tar; a zip is taken whole and
    # unpacked by the build.
    check spec.kind == dfkDataFile
    let versions = registeredVersions("texGyreFontsSource")
    check versions.len == 1
    check versions[0].version == TexGyreVersion

  test "unpacks the OTFs with unzip":
    check registeredAuthoredNativeBuildDeps("texGyreFontsSource") ==
      @TexGyreNativeBuildDeps
    check registeredBuildDeps("texGyreFontsSource").len == 0
    check registeredRuntimeDeps("texGyreFontsSource").len == 0
    let commands = shellCommands()
    check TexGyreFaces.len == 33
    for family in TexGyreFamilies:
      check TexGyreFaces.anyIt(it.startsWith("texgyre" & family & "-"))
    check TexGyreUnzipFaces in commands
    for face in TexGyreFaces:
      check commands.anyIt(it.startsWith("unzip ") and
        "$extracted/source" in it and " " & face & " " in it and
        it.endsWith(" -d $out/" & TexGyreFontDir))
    check commands.allIt("*" notin it)

  test "ships the GUST Font License":
    let commands = shellCommands()
    check commands.anyIt("$extracted/../" & TexGyreLicense in it)
    check "version 1.0, dated 22 June 2009, of the GUST Font License" in
      LicenseText

  test "publishes the texGyreFonts collection":
    let artifacts = registeredArtifacts("texGyreFontsSource")
    check artifacts.mapIt(it.artifactName) == @["texGyreFonts"]
    check artifacts[0].artifactName == TexGyreArtifact
    check artifacts[0].kind == dakFiles

  test "the built output installs exactly the listed faces (opt-in: needs a build)":
    if not dirExists(BuiltMirror / "usr" / TexGyreFontDir):
      skip()
    else:
      check installedFiles(BuiltMirror / "usr" / TexGyreFontDir) ==
        sorted(@TexGyreFaces)

  test "leaves the face manifest the stage-copy publishes":
    # The standard provider's stage-copy takes the first regular file
    # at `$out/share/<artifact>` or `$out/<artifact>`.
    let commands = shellCommands()
    check commands[^1] == TexGyreFaceManifest
    check TexGyreFaceManifest.endsWith(" > $out/" & TexGyreArtifact)
    for face in TexGyreFaces:
      check " " & TexGyreFontDir & "/" & face & " " in
        TexGyreFaceManifest

  test "the built $out holds the manifest the stage-copy probes (opt-in: needs a build)":
    let builtOut = currentSourcePath().parentDir /
      ".repro/build/from-source-custom/texGyreFontsSource"
    if not dirExists(builtOut):
      skip()
    else:
      check fileExists(builtOut / "share" / TexGyreArtifact) or
        fileExists(builtOut / TexGyreArtifact)
      if fileExists(builtOut / TexGyreArtifact):
        for line in readFile(builtOut / TexGyreArtifact).splitLines():
          if line.len > 0:
            check fileExists(builtOut / line)
