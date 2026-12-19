## Interface and graph-shape tests for the OpenSFX base-set recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/openttd-opensfx/repro" as opensfxInterface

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

suite "openttdOpensfxSource base-set recipe":
  test "pins upstream's release zip by its published digest":
    let spec = registeredFetchSpec("openttdOpensfxSource")
    check spec.url == OpensfxSourceUrl
    check spec.url == "https://cdn.openttd.org/opensfx-releases/1.0.3/opensfx-1.0.3-all.zip"
    check spec.hashHex == OpensfxSourceHash
    check spec.hashAlg == dshaSha256
    # The fetch step extracts tars only; the zip is kept whole.
    check spec.kind == dfkDataFile

    let versions = registeredVersions("openttdOpensfxSource")
    check versions.len == 1
    check versions[0].version == OpensfxVersion
    check versions[0].sourceRevision == OpensfxVersion
    check versions[0].sourceUrl == OpensfxSourceUrl
    check versions[0].sourceRepository == OpensfxSourceRepository

  test "declares the unpacking tools and no link dependencies":
    check registeredAuthoredNativeBuildDeps("openttdOpensfxSource") ==
      @OpensfxNativeBuildDeps
    check registeredBuildDeps("openttdOpensfxSource").len == 0
    check registeredRuntimeDeps("openttdOpensfxSource").len == 0

  test "the Makefile unpacks, verifies and installs the release tar":
    check OpensfxTar == "opensfx-1.0.3.tar"
    check OpensfxTarHash.len == 64
    check "\tpython3 -I -m zipfile -e source ." in OpensfxMakefile
    check OpensfxMakefile.anyIt(
      it.contains(OpensfxTarHash & "  " & OpensfxTar) and
        it.contains("sha256sum -c -"))
    check OpensfxMakefile[^1] ==
      "\tcp opensfx-1.0.3.tar $(DESTDIR)/usr/share/games/openttd/baseset/opensfx-1.0.3.tar"
    # Recipe lines start with a tab, as make requires.
    for line in OpensfxMakefile:
      check line.startsWith("\t") or line.endsWith(OpensfxTar) or
        line.endsWith(": source")

  test "the Makefile is written by the configure step, quoted for sh":
    let command = writeMakefileCommand(OpensfxMakefile, "src/Makefile")
    check command.startsWith("printf '%s\\n' 'all: opensfx-1.0.3.tar' ")
    check command.endsWith(" > src/Makefile")
    check writeMakefileCommand(["it's"], "f") == "printf '%s\\n' 'it'\\''s' > f"
    resetBuildActionRegistry()
    buildOpenttdOpensfxSourcePackage()
    var writers = 0
    for action in registeredBuildActions():
      if action.hasArg("argv") and
          action.argByName("argv").encodedValues().anyIt(it.contains(command)):
        inc writers
    check writers == 1

  test "drives the written Makefile without a configure step":
    resetBuildActionRegistry()
    buildOpenttdOpensfxSourcePackage()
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
    let artifacts = registeredArtifacts("openttdOpensfxSource")
    check artifacts.mapIt(it.artifactName) == @["baseset"]
    check artifacts[0].packageName == "openttdOpensfxSource"

  test "the canonical interface names the same version and collection":
    discard opensfxInterface.openttd_opensfx
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "openttd-opensfx":
        found = true
        check pkg.executables.len == 0
        check pkg.libraries.len == 0
        let versions = registeredVersions("openttd-opensfx")
        check versions.len == 1
        check versions[0].version == OpensfxVersion
        check versions[0].sourceRepository == OpensfxSourceRepository
    check found
