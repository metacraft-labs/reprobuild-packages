## Contract tests for the nmon source recipe.
##
## nmon is one C file compiled by hand. The tests read back the pinned
## archive, the dependency interface, the patch to its program name scan,
## and the single compile step: which file it compiles, which platform
## define it can pick, and how it links ncurses.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("nmonSource")
  buildNmonSourcePackage()
  registeredShellActions("nmonSource").mapIt(it.command)

suite "nmonSource source recipe":
  test "pins the 16t release archive by SourceForge's digest":
    let spec = registeredFetchSpec("nmonSource")
    check spec.url == NmonSourceUrl
    check spec.url ==
      "https://downloads.sourceforge.net/project/nmon/nmon16t_code_binaries.tar.gz"
    check spec.hashHex ==
      "3670961c78adf3be0f40cbffbd551c8ea7e982a56e1ffa2aa12ef66cdadc2f51"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The archive has no top-level directory.
    check spec.extractStrip == 0

    let versions = registeredVersions("nmonSource")
    check versions.len == 1
    check versions[0].version == NmonVersion
    check versions[0].sourceRevision == "16t"
    check versions[0].sourceRepository == NmonSourceRepository

  test "declares the complete dependency interface":
    check registeredAuthoredNativeBuildDeps("nmonSource") ==
      @NmonNativeBuildDeps
    check registeredBuildDeps("nmonSource") == @NmonBuildDeps
    check registeredRuntimeDeps("nmonSource") == @NmonRuntimeDeps
    check "ncurses >=6.0" in registeredBuildDeps("nmonSource")
    check "ncurses >=6.0" in registeredRuntimeDeps("nmonSource")

  test "stops the program name scan at the last slash, and checks the patch":
    let commands = buildCommands()
    let patches = commands.filterIt(it.startsWith("sed "))
    check patches.len == 1
    let patch = patches[0]
    check patch == NmonProgramNameFix
    # The release's source is copied, patched, into a scratch directory under
    # $out; the extracted tree is not modified.
    check NmonPatchedSource == "$out/.nmon-build/nmon16t.c"
    check "$extracted/nmon16t.c > $out/.nmon-build/nmon16t.c" in patch
    check "-i" notin patch.split(' ')
    # Only the assignment inside the scan gains a `break;`.
    check "'s/progname = &progname\\[i + 1\\];/& break;/'" in patch
    # A source the expression no longer matches stops the build.
    check ("grep -q 'progname = &progname\\[i + 1\\]; break;' " &
      NmonPatchedSource) in patch
    check patch.endsWith(
      " || { echo 'nmon: the program name fix did not apply' >&2; exit 1; }")

    # The scratch directory exists before the patch, the compile reads the
    # patched copy, and the directory is removed once nmon is linked.
    let mkdirAt = commands.find("mkdir -p $out/bin " & NmonScratch)
    let patchAt = commands.find(patch)
    let compileAt = commands.find(NmonCompile)
    let cleanupAt = commands.find("rm -rf " & NmonScratch)
    check mkdirAt >= 0
    check mkdirAt < patchAt
    check patchAt < compileAt
    check compileAt < cleanupAt
    check cleanupAt == commands.high

  test "compiles the release's one source file, not its prebuilt binaries":
    let commands = buildCommands()
    let compiles = commands.filterIt("gcc " in it)
    check compiles.len == 1
    let compile = compiles[0]
    check " " & NmonPatchedSource & " " in compile
    check "$extracted" notin compile
    check "-o $out/bin/nmon " in compile
    check "-O2 -Wall" in compile
    # Upstream's Makefile is not used: it names its output after the build
    # host's /etc/os-release.
    check commands.allIt("make" notin it)
    check commands.allIt("nmon_X86_" notin it)

  test "defines exactly one platform, chosen like upstream's Makefile":
    let compile = buildCommands().filterIt("gcc " in it)[0]
    check compile.startsWith("case \"$(uname -m)\" in ")
    for arm in ["x86_64) platform=X86 ;;", "aarch64) platform=ARM ;;",
                "ppc64le) platform=POWER ;;", "s390x) platform=MAINFRAME ;;"]:
      check arm in compile
    # An unknown machine stops the build instead of compiling without a
    # platform, which the source does not support.
    check "*) echo \"nmon: no platform define for $(uname -m)\" >&2; exit 1 ;;" in
      compile
    check compile.count("-D ") == 1
    check "-D \"$platform\"" in compile

  test "links the catalog ncurses' wide and terminfo libraries and libm":
    let compile = buildCommands().filterIt("gcc " in it)[0]
    check NmonNcurseswLibs == "-lncursesw -ltinfow"
    check NmonNcurseswLibs in compile
    # pkg-config would answer for another ncurses (the catalog's installs no
    # .pc file); a binary linked against two ncurses builds crashes.
    check "pkg-config" notin compile
    check "pkg-config" notin registeredAuthoredNativeBuildDeps("nmonSource")
    # Libraries come after the source file, so an `--as-needed` linker
    # still keeps them.
    check compile.find("nmon16t.c") < compile.find(NmonNcurseswLibs)
    check compile.endsWith(" -lm")

  test "publishes the single program":
    let artifacts = registeredArtifacts("nmonSource")
    check artifacts.mapIt(it.artifactName) == @["nmon"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "nmonSource"
