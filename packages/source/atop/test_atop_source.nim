## Interface and graph-shape tests for the atop source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

proc prepareScript(): string =
  ## The `sh -c` script that patches the source and copies it into the
  ## build tree (the configure edge of a `skipConfigure` build).
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "cp -aL " in argv[2]:
      return argv[2]
  raise newException(ValueError, "source preparation action not found")

suite "atopSource source recipe":
  test "pins the atoptool.nl release tarball":
    let spec = registeredFetchSpec("atopSource")
    check spec.url == AtopSourceUrl
    check spec.url ==
      "https://www.atoptool.nl/download/atop-2.13.0.tar.gz"
    check spec.hashHex == AtopSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("atopSource")
    check versions.len == 1
    check versions[0].version == AtopVersion
    check versions[0].sourceRevision == "v" & AtopVersion
    check versions[0].sourceUrl == AtopSourceUrl
    check versions[0].sourceRepository == AtopSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("atopSource") ==
      @AtopNativeBuildDeps
    check registeredBuildDeps("atopSource") == @AtopBuildDeps
    check registeredRuntimeDeps("atopSource") == @AtopRuntimeDeps
    # The three libraries the Makefile links, GLib through pkg-config.
    for lib in ["ncurses", "zlib", "glib2"]:
      check registeredBuildDeps("atopSource").anyIt(it.startsWith(lib & " "))
      check registeredRuntimeDeps("atopSource").anyIt(it.startsWith(lib & " "))
    check "pkg-config" in registeredAuthoredNativeBuildDeps("atopSource")

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildAtopSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argValues("vars")
      for value in AtopMakeVars:
        check value in vars
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["repro_install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "links the catalog ncurses' wide and terminfo libraries by name":
    check AtopNcurseswLibs == "-lncursesw -ltinfow"
    # pkg-config would answer for another ncurses (the catalog's installs no
    # .pc file), and mixing two ncurses builds crashes the program.
    check "PKG_CONFIG" notin AtopNcurseswLibs
    check "NCURSESW_LIBS=-lncursesw -ltinfow" in AtopMakeVars
    resetBuildActionRegistry()
    buildAtopSourcePackage()
    let script = prepareScript()
    check AtopNcursesPatch in script
    check "s/-lncursesw -lz/$(NCURSESW_LIBS) -lz/" in AtopNcursesPatch

  test "installs the programs and manual pages, nothing under etc or var":
    resetBuildActionRegistry()
    buildAtopSourcePackage()
    let script = prepareScript()
    check AtopInstallPatch in script
    # Idempotent: a second preparation of the same tree does not append
    # the target twice.
    check AtopInstallPatch.startsWith("grep -q '^repro_install:' ")
    const copied =
      "cp atop atopacctd atopconvert atopcat atophide $(DESTDIR)/usr/bin/"
    check copied in AtopInstallPatch
    for program in AtopPrograms:
      if program == "atopsar":
        # Upstream's own layout: atop reports sar-style under this name.
        check "ln -sf atop $(DESTDIR)/usr/bin/atopsar" in AtopInstallPatch
      else:
        check (" " & program & " ") in copied
    for page in AtopManPages:
      check page in AtopInstallPatch
    for forbidden in ["/etc", "/var", "systemd", "atopgpud", "chown",
                      "systemctl"]:
      check forbidden notin AtopInstallPatch

  test "publishes the six programs":
    let artifacts = registeredArtifacts("atopSource")
    check artifacts.mapIt(it.artifactName) == @AtopPrograms
    for artifact in artifacts:
      check artifact.packageName == "atopSource"
      check artifact.kind == dakExecutable
