## Contract tests for the dos2unix source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name:
      if arg.encodedValue.len > 0:
        return arg.encodedValue.split('\x1f')
      return @[]

suite "dos2unixSource source recipe":
  test "pins the upstream 7.5.8 release tarball":
    let spec = registeredFetchSpec("dos2unixSource")
    check spec.kind == dfkTarball
    check spec.url == Dos2unixSourceUrl
    check spec.url.endsWith("/dos2unix-7.5.8.tar.gz")
    check spec.hashAlg == dshaSha256
    check spec.hashHex == Dos2unixSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("dos2unixSource")
    check versions.len == 1
    check versions[0].version == Dos2unixVersion
    check versions[0].sourceUrl == Dos2unixSourceUrl
    check versions[0].sourceRepository == Dos2unixSourceRepository

  test "declares only a compiler and make":
    check registeredAuthoredNativeBuildDeps("dos2unixSource") ==
      @Dos2unixNativeBuildDeps
    # NLS is off, so neither gettext's msgfmt nor libintl is needed; the
    # shipped manual pages mean no pod2man or po4a either.
    let deps = registeredNativeBuildDeps("dos2unixSource") &
      registeredBuildDeps("dos2unixSource")
    for absent in ["gettext", "perl", "po4a"]:
      check not deps.anyIt(it.startsWith(absent))

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildDos2unixSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName != "make":
        continue
      let vars = action.argValues("vars")
      for value in Dos2unixMakeVars:
        check value in vars
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes both converters":
    let artifacts = registeredArtifacts("dos2unixSource")
    check artifacts.mapIt(it.artifactName) == @["dos2unix", "unix2dos"]
    for artifact in artifacts:
      check artifact.kind == dakExecutable
