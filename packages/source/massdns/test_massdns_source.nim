## Interface and graph-shape tests for the massdns source recipe.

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

proc configureScript(): string =
  ## The shell text of the configure action, which applies `srcPatches`
  ## before it copies the tree.
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if "cp -aL" in arg.encodedValue:
        return arg.encodedValue
  ""

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "massdnsSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("massdnsSource")
    check spec.url == MassdnsSourceUrl
    check spec.url ==
      "https://github.com/blechschmidt/massdns/archive/refs/tags/v1.1.0.tar.gz"
    check spec.hashHex ==
      "93b14431496b358ee9f3a5b71bd9618fe4ff1af8c420267392164f7b2d949559"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("massdnsSource")
    check versions.len == 1
    check versions[0].version == MassdnsVersion
    check versions[0].sourceRevision == "v1.1.0"
    check versions[0].sourceRepository == MassdnsSourceRepository

  test "declares a compiler, make and the install tools, and no libraries":
    check registeredAuthoredNativeBuildDeps("massdnsSource") ==
      @MassdnsNativeBuildDeps
    check registeredBuildDeps("massdnsSource").len == 0
    check registeredRuntimeDeps("massdnsSource").len == 0

  test "stamps the tag instead of running git describe":
    # Without the override the Makefile runs `git describe`, which fails in
    # an extracted tarball and leaves `--version` empty.
    check MassdnsMakeVars ==
      ["PROJECT_FLAGS=-DMASSDNS_REVISION='\"v1.1.0\"'"]

  test "builds the default target and installs through the staged target":
    resetBuildActionRegistry()
    buildMassdnsSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in MassdnsMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @[MassdnsInstallTarget]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "appends the install target to the Makefile through srcPatches":
    resetBuildActionRegistry()
    buildMassdnsSourcePackage()
    let script = configureScript()
    checkpoint script
    let append = script.find(">> src/Makefile")
    check append >= 0
    # Applied before the configure step copies the tree, and only once.
    check append < script.find("cp -aL")
    check script.count(">> src/Makefile") == 1
    check "grep -q '^repro_install:' src/Makefile ||" in script
    check "'.PHONY: repro_install' 'repro_install:'" in script
    for line in [
        "mkdir -p $(DESTDIR)/usr/bin $(DESTDIR)/usr/share/man/man1",
        "cp bin/massdns $(DESTDIR)/usr/bin/massdns",
        "chmod 0755 $(DESTDIR)/usr/bin/massdns",
        "cp doc/massdns.1 $(DESTDIR)/usr/share/man/man1/massdns.1",
        "chmod 0644 $(DESTDIR)/usr/share/man/man1/massdns.1"]:
      check ("'\\t" & line & "'") in script

  test "publishes the single command":
    let artifacts = registeredArtifacts("massdnsSource")
    check artifacts.mapIt(it.artifactName) == @["massdns"]
    check artifacts[0].packageName == "massdnsSource"
    check artifacts[0].kind == dakExecutable
