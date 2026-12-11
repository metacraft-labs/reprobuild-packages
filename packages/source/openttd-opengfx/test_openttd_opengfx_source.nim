## Interface and graph-shape tests for the OpenGFX base-set recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/openttd-opengfx/repro" as opengfxInterface

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc hasArg(action: BuildActionDef; name: string): bool =
  action.call.arguments.anyIt(it.name == name)

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "openttdOpengfxSource base-set recipe":
  test "pins upstream's release zip by its published digest":
    let spec = registeredFetchSpec("openttdOpengfxSource")
    check spec.url == OpengfxSourceUrl
    check spec.url == "https://cdn.openttd.org/opengfx-releases/8.0/opengfx-8.0-all.zip"
    check spec.hashHex == OpengfxSourceHash
    check spec.hashAlg == dshaSha256
    # The fetch step extracts tars only; the zip is kept whole.
    check spec.kind == dfkDataFile

    let versions = registeredVersions("openttdOpengfxSource")
    check versions.len == 1
    check versions[0].version == OpengfxVersion
    check versions[0].sourceRevision == OpengfxVersion
    check versions[0].sourceUrl == OpengfxSourceUrl
    check versions[0].sourceRepository == OpengfxSourceRepository

  test "declares the unpacking tools and no link dependencies":
    check registeredAuthoredNativeBuildDeps("openttdOpengfxSource") ==
      @OpengfxNativeBuildDeps
    check registeredBuildDeps("openttdOpengfxSource").len == 0
    check registeredRuntimeDeps("openttdOpengfxSource").len == 0

  test "the Makefile unpacks, verifies and installs the release tar":
    check OpengfxTar == "opengfx-8.0.tar"
    check OpengfxTarHash.len == 64
    check "\tpython3 -I -m zipfile -e source ." in OpengfxMakefile
    check OpengfxMakefile.anyIt(
      it.contains(OpengfxTarHash & "  " & OpengfxTar) and
        it.contains("sha256sum -c -"))
    check OpengfxMakefile[^1] ==
      "\tcp opengfx-8.0.tar $(DESTDIR)/usr/share/games/openttd/baseset/opengfx-8.0.tar"
    # Recipe lines start with a tab, as make requires.
    for line in OpengfxMakefile:
      check line.startsWith("\t") or line.endsWith(OpengfxTar) or
        line.endsWith(": source")

  test "the Makefile is written by the configure step, quoted for sh":
    let command = writeMakefileCommand(OpengfxMakefile, "src/Makefile")
    check command.startsWith("printf '%s\\n' 'all: opengfx-8.0.tar' ")
    check command.endsWith(" > src/Makefile")
    check writeMakefileCommand(["it's"], "f") == "printf '%s\\n' 'it'\\''s' > f"
    resetBuildActionRegistry()
    buildOpenttdOpengfxSourcePackage()
    var writers = 0
    for action in registeredBuildActions():
      if action.hasArg("argv") and
          action.argByName("argv").encodedValues().anyIt(it.contains(command)):
        inc writers
    check writers == 1

  test "drives the written Makefile without a configure step":
    resetBuildActionRegistry()
    buildOpenttdOpengfxSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check action.argByName("vars").encodedValues().anyIt(
          it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the base set as one files collection":
    let artifacts = registeredArtifacts("openttdOpengfxSource")
    check artifacts.mapIt(it.artifactName) == @["baseset"]
    check artifacts[0].packageName == "openttdOpengfxSource"

  test "the canonical interface names the same version and collection":
    discard opengfxInterface.openttd_opengfx
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "openttd-opengfx":
        found = true
        check pkg.executables.len == 0
        check pkg.libraries.len == 0
        let versions = registeredVersions("openttd-opengfx")
        check versions.len == 1
        check versions[0].version == OpengfxVersion
        check versions[0].sourceRepository == OpengfxSourceRepository
    check found
