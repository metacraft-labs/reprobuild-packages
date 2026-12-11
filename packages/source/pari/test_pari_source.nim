## Contract tests for the PARI/GP source recipe.
##
## They check the release pin, the libraries it builds against, the
## `Configure` options (including the `threads` configurable) and the
## artifacts the recipe publishes. They do not replace a real from-source
## build.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc actionById(id: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.id == id:
      return action
  raise newException(ValueError, "action not found: " & id)

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/Configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

suite "pariSource source recipe":
  test "pins the upstream 2.19.1 release and its published digest":
    let versions = registeredVersions("pariSource")
    check versions.len == 1
    check versions[0].version == PariVersion
    check versions[0].sourceRevision == "2.19.1"
    check versions[0].sourceUrl == PariSourceUrl
    check versions[0].sourceRepository == PariSourceRepository

    let fetch = registeredFetchSpec("pariSource")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://pari.math.u-bordeaux.fr/pub/pari/unix/pari-2.19.1.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "419553b11ff8c3ecb8e9031b7d91d7cee003a5d721e685fcb499565c96fe2943"
    check fetch.extractStrip == 1

  test "builds and runs against the catalog's gmp, readline and ncurses":
    check registeredBuildDeps("pariSource") == @PariLibraryDeps
    check registeredRuntimeDeps("pariSource") == @PariLibraryDeps
    let nativeDeps = registeredAuthoredNativeBuildDeps("pariSource")
    for tool in ["gcc >=11", "make >=4", "perl >=5", "gzip"]:
      check tool in nativeDeps
    for tool in ["texlive", "tex", "libx11", "autoconf", "automake"]:
      check not nativeDeps.anyIt(it.startsWith(tool))

  test "every build action sees gmp and readline":
    resetBuildActionRegistry()
    buildPariSourcePackage()
    for dep in ["gmp", "readline", "ncurses"]:
      check dep in configureAction().toolIdentityRefs
      for id in ["autotools-make-build-pariSource-src",
                 "autotools-make-install-pariSource-src"]:
        check dep in actionById(id).toolIdentityRefs

  test "the threads configurable is declared and on by default":
    check PariThreadsConfigKey in registeredConfigKeys()
    check pariThreadsRequested()

  test "runs Configure in the source tree and checks what it found":
    resetBuildActionRegistry()
    buildPariSourcePackage()
    let script = configureAction().argValues("argv")[2]
    check "cd src && " in script
    check ("../src/Configure --prefix=/usr --with-gmp --graphic=svg " &
      "--with-readline=" & pariReadlinePrefix() & " --mt=pthread && ( " &
      PariKernelCheck & " ) && ( " & PariReadlineCheck & " )") in script
    check not script.contains("rm -rf")

  test "clears an inherited LD, so Configure links with the C compiler":
    resetBuildActionRegistry()
    buildPariSourcePackage()
    for action in [configureAction(),
                   actionById("autotools-make-build-pariSource-src"),
                   actionById("autotools-make-install-pariSource-src")]:
      check ("LD", "") in action.env

  test "passes the catalog's from-source readline prefix to Configure":
    check pariReadlinePrefix().endsWith(
      "/readline/.repro/output/install/usr")
    let saved = getEnv("REPRO_FROM_SOURCE_ROOT")
    putEnv("REPRO_FROM_SOURCE_ROOT", "/sources")
    try:
      check pariReadlinePrefix() ==
        "/sources/readline/.repro/output/install/usr"
      check "--with-readline=/sources/readline/.repro/output/install/usr" in
        pariConfigureOptions(true)
    finally:
      if saved.len > 0:
        putEnv("REPRO_FROM_SOURCE_ROOT", saved)
      else:
        delEnv("REPRO_FROM_SOURCE_ROOT")

  test "turning threads off drops --mt=pthread":
    setConfigurable[bool](PariThreadsConfigKey, false)
    try:
      resetBuildActionRegistry()
      buildPariSourcePackage()
      let script = configureAction().argValues("argv")[2]
      check ("../src/Configure --prefix=/usr --with-gmp --graphic=svg " &
        "--with-readline=" & pariReadlinePrefix() & " && ") in script
      check not script.contains("--mt=")
    finally:
      resetConfigurable(PariThreadsConfigKey)
    check pariThreadsRequested()

  test "makes gp instead of the help-only default goal":
    resetBuildActionRegistry()
    buildPariSourcePackage()
    let build = actionById("autotools-make-build-pariSource-src")
    let install = actionById("autotools-make-install-pariSource-src")
    check build.argValues("targets").len == 0
    for value in PariMakeVars:
      check value in build.argValues("vars")
      check value in install.argValues("vars")

  test "publishes gp and libpari":
    let artifacts = registeredArtifacts("pariSource")
    check artifacts.len == 2
    check artifacts.anyIt(it.artifactName == "gp" and
      it.kind == dakExecutable)
    check artifacts.anyIt(it.artifactName == "libPari" and
      it.kind == dakLibrary)
    check artifacts.allIt(it.packageName == "pariSource")
