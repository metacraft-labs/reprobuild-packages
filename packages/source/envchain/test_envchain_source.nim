## Interface and graph-shape tests for the envchain source recipe.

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
  buildEnvchainSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "envchainSource source recipe":
  test "pins the commit upstream tagged v1.1.0":
    let spec = registeredFetchSpec("envchainSource")
    check spec.kind == dfkGitArchive
    check spec.gitRevision == EnvchainCommit
    check spec.gitRevision == "d244e6a655d9a52d2bc1ea546c6708293816fa0b"
    check spec.hashHex == EnvchainArchiveSha256
    check spec.hashHex ==
      "fb99158587c8431c8649d42fc3d8cf4b1a2447195adb2bc48e835bf0534bf082"
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 0

    let versions = registeredVersions("envchainSource")
    check versions.len == 1
    check versions[0].version == EnvchainVersion
    check versions[0].version == "1.1.0"
    check versions[0].sourceRevision == "v1.1.0"
    check versions[0].sourceUrl == EnvchainGitUrl
    check versions[0].sourceRepository == EnvchainGitUrl

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("envchainSource") ==
      @EnvchainNativeBuildDeps
    check registeredBuildDeps("envchainSource") == @EnvchainBuildDeps
    check registeredRuntimeDeps("envchainSource") == @EnvchainBuildDeps
    check "libsecret" in registeredBuildDeps("envchainSource")
    check "readline" in registeredBuildDeps("envchainSource")

  test "drives the upstream Makefile without a configure step":
    let actions = makeActions()
    var builds, installs = 0
    for action in actions:
      let vars = action.argByName("vars").encodedValues()
      for value in EnvchainMakeVars:
        check value in vars
      # CFLAGS on the command line would replace the Makefile's
      # `CFLAGS +=` lines, libsecret's include flags among them.
      check vars.allIt(not it.startsWith("CFLAGS="))
      check vars.allIt(not it.startsWith("LIBS="))
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["repro_install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "installs the binary under /usr, not under DESTDIR/bin":
    check EnvchainInstallPatch.endsWith(">> ./src/Makefile")
    check "repro_install:" in EnvchainInstallPatch
    check "$(DESTDIR)/usr/bin/envchain" in EnvchainInstallPatch
    check "$(DESTDIR)/bin" notin EnvchainInstallPatch

  test "publishes the envchain command":
    let artifacts = registeredArtifacts("envchainSource")
    check artifacts.mapIt(it.artifactName) == @["envchain"]
    check artifacts[0].packageName == "envchainSource"
    check artifacts[0].kind == dakExecutable
