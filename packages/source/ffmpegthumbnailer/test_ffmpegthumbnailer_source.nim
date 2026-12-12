## Contract tests for the ffmpegthumbnailer source recipe and its interface.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/ffmpegthumbnailer/repro" as ffmpegthumbnailerInterface

proc actionArgumentsMention(text: string): bool =
  ## Whether any registered build action passes `text` in an argument.
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if text in arg.encodedValue:
        return true
  false

suite "ffmpegthumbnailerSource source recipe":
  test "pins the v2.4.2 tag archive":
    let spec = registeredFetchSpec("ffmpegthumbnailerSource")
    check spec.kind == dfkTarball
    check spec.url == FfmpegthumbnailerSourceUrl
    check spec.url.endsWith("/archive/refs/tags/v2.4.2.tar.gz")
    check spec.hashAlg == dshaSha256
    check spec.hashHex == FfmpegthumbnailerSourceHash
    check spec.extractStrip == 1

    let versions = registeredVersions("ffmpegthumbnailerSource")
    check versions.len == 1
    check versions[0].version == FfmpegthumbnailerVersion
    check versions[0].sourceRevision == "v" & FfmpegthumbnailerVersion
    check versions[0].sourceUrl == FfmpegthumbnailerSourceUrl
    check versions[0].sourceRepository == FfmpegthumbnailerSourceRepository

  test "builds against the catalog's FFmpeg, libjpeg, libpng and zlib":
    check registeredAuthoredNativeBuildDeps("ffmpegthumbnailerSource") ==
      @FfmpegthumbnailerNativeBuildDeps
    check registeredBuildDeps("ffmpegthumbnailerSource") ==
      @FfmpegthumbnailerBuildDeps
    check registeredRuntimeDeps("ffmpegthumbnailerSource") ==
      @FfmpegthumbnailerBuildDeps

  test "configures the shared library, both thumbnailer entries and no tests":
    resetBuildActionRegistry()
    buildFfmpegthumbnailerSourcePackage()
    for cacheVar in FfmpegthumbnailerCacheVars:
      check actionArgumentsMention(cacheVar)
    check actionArgumentsMention("ENABLE_TESTS=OFF")
    check actionArgumentsMention("ENABLE_THUMBNAILER=ON")
    check actionArgumentsMention("ENABLE_AUDIO_THUMBNAILER=ON")
    check not actionArgumentsMention("ENABLE_STATIC=ON")

  test "restricts both thumbnailer entries to local files":
    # Unit tests register no patch action (no project root), so check that
    # the recipe hands the patches to cmake_package.
    const recipeText = staticRead("repro.nim")
    check "srcPatches = @FfmpegthumbnailerEntryPatches" in recipeText
    for entry in [FfmpegthumbnailerVideoEntry, FfmpegthumbnailerAudioEntry]:
      check entry.startsWith("src/dist/")
      check entry.endsWith(".thumbnailer")
    let rewrite = FfmpegthumbnailerEntryPatches[0]
    check "Exec=ffmpegthumbnailer -P file " in rewrite
    check FfmpegthumbnailerVideoEntry in rewrite
    check FfmpegthumbnailerAudioEntry in rewrite
    var guarded = 0
    for patch in FfmpegthumbnailerEntryPatches:
      if patch.startsWith("grep -q '^Exec=ffmpegthumbnailer -P file '"):
        inc guarded
    check guarded == 2
    var playlistTypes = ""
    for patch in FfmpegthumbnailerEntryPatches:
      if patch.startsWith("sed -i"):
        playlistTypes.add(patch)
    for mimeType in ["mpegurl", "audio/scpls", "audio/x-ms-asx",
        "audio/x-ms-wax"]:
      check mimeType in playlistTypes

  test "publishes the executable and the library":
    let artifacts = registeredArtifacts("ffmpegthumbnailerSource")
    check artifacts.mapIt(it.artifactName) ==
      @["ffmpegthumbnailer", "libFfmpegthumbnailer"]
    check artifacts.allIt(it.packageName == "ffmpegthumbnailerSource")
    check artifacts[0].kind == dakExecutable
    check artifacts[1].kind == dakLibrary

suite "ffmpegthumbnailer interface":
  test "names what the recipe publishes":
    discard ffmpegthumbnailerInterface.ffmpegthumbnailer
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "ffmpegthumbnailer":
        found = true
        check pkg.executables.mapIt(it.exportName) == @["ffmpegthumbnailer"]
        check pkg.libraries.mapIt(it.name) == @["libFfmpegthumbnailer"]
        check pkg.tarballProvisioning.len == 0
    check found
