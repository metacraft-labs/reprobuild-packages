## The hashdeep from-source recipe and the interface it realizes.
##
## The recipe and `packages/interfaces/hashdeep` describe one package; the
## last suite reads the interface back so a version bump or a command added
## on one side without the other fails here rather than at a consumer's
## resolve. The patch files are checked against the commits they claim to
## be, since nothing else ties the two together.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/hashdeep/repro as hashdeepInterface

proc configureScript(): string =
  ## The configure action's script, from a fresh registration.
  resetBuildActionRegistry()
  buildHashdeepSourcePackage()
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if "autoreconf -fi" in arg.encodedValue:
        return arg.encodedValue
  raise newException(ValueError, "no configure action")

suite "hashdeep source recipe":
  test "pins the release-4.4 tag archive by Debian's recorded checksum":
    let spec = registeredFetchSpec("hashdeepSource")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://deb.debian.org/debian/pool/main/h/hashdeep/hashdeep_4.4.orig.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "dbda8ab42a9c788d4566adcae980d022d8c3d52ee732f1cbfa126c551c8fcc46"
    check spec.extractStrip == 1

    let versions = registeredVersions("hashdeepSource")
    check versions.len == 1
    check versions[0].version == HashdeepVersion
    check versions[0].sourceRevision == "release-4.4"
    check versions[0].sourceUrl == HashdeepSourceUrl
    check versions[0].sourceRepository == HashdeepSourceRepository

  test "declares the autotools bootstrap and the patch tool":
    check registeredAuthoredNativeBuildDeps("hashdeepSource") ==
      @HashdeepNativeBuildDeps
    check registeredBuildDeps("hashdeepSource").len == 0
    check registeredRuntimeDeps("hashdeepSource").len == 0

  test "publishes the six commands":
    let artifacts = registeredArtifacts("hashdeepSource")
    check artifacts.mapIt(it.artifactName) == @HashdeepCommands
    check artifacts.allIt(it.kind == dakExecutable)
    check artifacts.allIt(it.packageName == "hashdeepSource")

  test "applies both patches once, then regenerates configure":
    let script = configureScript()
    let patchStep = hashdeepSourcePatches()[0]
    check patchStep in script
    check script.find(patchStep) < script.find("autoreconf -fi")
    check patchStep.startsWith("[ -e src/.repro-patches-applied ] || (cd src && ")
    check "GIT_CEILING_DIRECTORIES=" in patchStep
    let first = patchStep.find("../patches/fix-cpp-defect-report-1512.patch")
    let second = patchStep.find("../patches/string-literal-spacing.patch")
    check first > 0
    check second > first
    check patchStep.endsWith(" && : > ../src/.repro-patches-applied)")
    check "./configure" notin script

suite "hashdeep patches":
  let recipeDir = currentSourcePath.parentDir

  test "each patch file is the upstream commit nixpkgs applies":
    let dr1512 = readFile(recipeDir / HashdeepPatches[0])
    check dr1512.startsWith("From 6ef69a26126ee4e69a25392fd456b8a66c51dffd ")
    check "if(fdht->base>0){" in dr1512
    check "if(fdht->base != (void *) -1){" in dr1512
    let spacing = readFile(recipeDir / HashdeepPatches[1])
    check spacing.startsWith("From 18a6b5d57f7a648d2b7dcc6e50ff00a1e4b05fcc ")

  test "the patches touch only the C++ sources":
    for patch in HashdeepPatches:
      for line in readFile(recipeDir / patch).splitLines():
        if line.startsWith("+++ "):
          check line.startsWith("+++ b/src/")

suite "hashdeep interface":
  test "names the version and the six commands the recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "hashdeep")
    check hits.len == 1
    if hits.len == 1:
      check hits[0].executables.mapIt(it.exportName) == @HashdeepCommands
      check hits[0].tarballProvisioning.len == 0
    let versions = registeredVersions("hashdeep")
    check versions.len == 1
    check versions[0].version == HashdeepVersion
    check versions[0].sourceRepository == HashdeepSourceRepository
