## Interface and graph-shape tests for the apg source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc makeActions(): seq[BuildActionDef] =
  resetBuildActionRegistry()
  buildApgSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "apgSource source recipe":
  test "pins the original 2.2.3 release tarball":
    let spec = registeredFetchSpec("apgSource")
    check spec.url == ApgSourceUrl
    check spec.url.endsWith("/apg-2.2.3.tar.gz")
    check spec.hashHex == ApgSourceSha256
    check spec.hashHex ==
      "69c9facde63958ad0a7630055f34d753901733d55ee759d08845a4eda2ba7dba"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("apgSource")
    check versions.len == 1
    check versions[0].version == ApgVersion
    check versions[0].version == "2.2.3"
    check versions[0].sourceRevision == ApgVersion
    check versions[0].sourceUrl == ApgSourceUrl
    check versions[0].sourceRepository == ApgSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("apgSource") == @ApgNativeBuildDeps
    check registeredBuildDeps("apgSource") == @ApgBuildDeps
    check registeredRuntimeDeps("apgSource") == @ApgBuildDeps

  test "carries Debian's code fixes":
    check ApgSourcePatches.anyIt("char salt[11];" in it and "apg.c" in it)
    check ApgSourcePatches.anyIt("typedef u_int32_t UL ;" in it and
      "#include <sys/types.h>" in it and "sha/sha.c" in it)
    check ApgSourcePatches.anyIt("typedef u_int32_t  LONG ;" in it and
      "sha/sha.h" in it)
    check ApgSourcePatches.anyIt("if( tmp == NULL)" in it and
      "strncmp(tmp, pass" in it and "restrict.c" in it)
    # Every patch edits the extracted source before the build copies it.
    check ApgSourcePatches.allIt("./src/" in it)

  test "builds the standalone tools with the SHA-1 generator":
    let actions = makeActions()
    var builds, installs = 0
    for action in actions:
      let vars = action.argByName("vars").encodedValues()
      for value in ApgMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      # The default target is `standalone`: apg and apgbfm, not apgd.
      check targets.allIt(it notin ["all", "cliserv", "apgd", "install"])
      if targets.len == 0:
        inc builds
      elif targets == @["repro_install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "installs both commands and their man pages under /usr":
    let install = ApgSourcePatches.filterIt("repro_install:" in it)
    check install.len == 1
    check "cp apg apgbfm $(DESTDIR)/usr/bin/" in install[0]
    check "doc/man/apg.1 doc/man/apgbfm.1 $(DESTDIR)/usr/share/man/man1/" in
      install[0]
    check "apgd" notin install[0]
    check "-o root" notin install[0]
    let artifacts = registeredArtifacts("apgSource")
    check artifacts.mapIt(it.artifactName) == @["apg", "apgbfm"]
    check artifacts.allIt(it.kind == dakExecutable)
