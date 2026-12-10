## Interface and graph-shape tests for the papirus-icon-theme source recipe.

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

proc shellScripts(): seq[string] =
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.name == "argv":
        let argv = arg.encodedValues()
        if argv.len == 3 and argv[0] == "sh":
          result.add(argv[2])

suite "papirusIconThemeSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("papirusIconThemeSource")
    check spec.url == PapirusSourceUrl
    check spec.url.startsWith(PapirusSourceRepository & "/archive/refs/tags/")
    check spec.url.endsWith("/" & PapirusVersion & ".tar.gz")
    check spec.hashHex == PapirusSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("papirusIconThemeSource")
    check versions.len == 1
    check versions[0].version == PapirusVersion
    check versions[0].sourceRevision == PapirusVersion
    check versions[0].sourceUrl == PapirusSourceUrl
    check versions[0].sourceRepository == PapirusSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("papirusIconThemeSource") ==
      @PapirusNativeBuildDeps
    check registeredBuildDeps("papirusIconThemeSource").len == 0
    check registeredRuntimeDeps("papirusIconThemeSource") ==
      @PapirusRuntimeDeps

  test "the configure stub delegates to upstream's Makefile in place":
    # The exact shell text: the stub writes a build-directory Makefile whose
    # install target runs `$(MAKE) -C <source> install`, so upstream's
    # `cp -R` copies the themes, symlinks included, straight from the
    # unpacked source.
    check PapirusConfigureStub ==
      """printf '%s\n' '#!/bin/sh' 'src=$(cd "$(dirname "$0")" && pwd)' """ &
      """'printf "all:\n\ninstall:\n\t\$(MAKE) -C %s install\n" "$src" > """ &
      """Makefile' > src/configure && chmod +x src/configure"""

  test "installs with upstream's Makefile and copies no source tree":
    resetBuildActionRegistry()
    buildPapirusIconThemeSourcePackage()
    let scripts = shellScripts()
    check scripts.len > 0
    var configured = false
    for script in scripts:
      check "cp -aL" notin script
      if "/configure" in script:
        configured = true
        check script.find(PapirusConfigureStub) < script.find("/configure")
    check configured
    var installs = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName == "make":
        let targets = action.argByName("targets").encodedValues()
        if targets == @["install"]:
          inc installs
          let vars = action.argByName("vars").encodedValues()
          check "PREFIX=/usr" in vars
          check vars.anyIt(it.startsWith("DESTDIR="))
    check installs == 1

  test "publishes the icon themes as files":
    let artifacts = registeredArtifacts("papirusIconThemeSource")
    check artifacts.mapIt(it.artifactName) == @["iconThemes"]
    check artifacts[0].packageName == "papirusIconThemeSource"
