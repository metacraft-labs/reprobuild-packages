## Tests for the perl-with-modules recipe: its declared inputs, and its
## assembly steps run against a fixture Perl prefix and fixture
## distribution commands, in paths with spaces in them.

import std/[os, strutils, unittest]

when defined(reproProviderMode) and defined(linux):
  import repro_core/ambient_execution

import repro_project_dsl

import ./repro

when defined(reproProviderMode) and defined(linux):
  var fixtureNumber = 0

  type Assembled = tuple[code: int, diagnostic: string, interpreterCopied: bool,
    interpreterRan: bool, modules: bool, staleRemoved: bool,
    stampPreserved: bool, aliasPresent: bool, coreKept: bool,
    programRelocated: bool, switchesKept: bool, othersUntouched: bool,
    programRuns: string, outDir: string, scriptWritten: bool,
    scriptRuns: string, aliasRuns: string]

  # The first lines of a program the `perl` recipe installs, verbatim from
  # Perl 5.40.0's `pod2man`, then a body.
  const ShippedProgram = "#!/usr/bin/perl\n" &
    "    eval 'exec /usr/bin/perl  -S $0 ${1+\"$@\"}'\n" &
    "        if 0; # ^ Run only under a shell\n" &
    "print \"fixture\\n\";\n"
  const RelocationPreamble = "#!/bin/sh\n" &
    "case $0 in */*) BIN_DIR=${0%/*} ;; *) BIN_DIR=. ;; esac\n" &
    "exec \"$BIN_DIR/perl\" -x \"$0\" \"$@\"\n"

  proc assembleFixture(layout: string): Assembled =
    ## Runs the recipe's steps the way its build does: the source Perl
    ## prefix sits where `sourcePackageInstallPath` finds it, and each
    ## distribution's command is on `PATH` and prints its tree.
    inc fixtureNumber
    let root = getTempDir() / ("repro-perl-assembly-" &
      $getCurrentProcessId() & "-" & $fixtureNumber)
    doAssert not dirExists(root)
    let sourceRoot = root / "source catalog"
    let prefix = sourceRoot / "perl" / ".repro/output/install/usr"
    let tools = root / "tools"
    let trees = root / "module trees"
    let outDir = root / "output prefix"
    let ranMarker = root / "perl-ran"
    let shellPath = uncontrolledFindExe("sh")
    doAssert shellPath.len > 0
    for path in [prefix / "bin", tools, outDir / ".stamps"]:
      createDir(path)
    if layout != "no-core-library":
      createDir(prefix / "lib/perl5/5.40.0/x86_64-linux")
      writeFile(prefix / "lib/perl5/5.40.0/strict.pm", "package strict; 1;\n")
    if layout == "two-core-libraries":
      createDir(prefix / "lib/perl5/5.38.2")
      writeFile(prefix / "lib/perl5/5.38.2/strict.pm", "package strict; 1;\n")
    writeFile(outDir / "old-file", "stale\n")
    writeFile(outDir / ".stamps/keep", "keep\n")
    # The interpreter, and the script the `perl` recipe runs it with.
    for name in ["perl.real", "perl"]:
      writeFile(prefix / "bin" / name, "#!" & shellPath & "\n: > " &
        quoteShell(ranMarker) & "\nexit 97\n")
      setFilePermissions(prefix / "bin" / name,
        {fpUserRead, fpUserWrite, fpUserExec})
    # Programs installed beside the interpreter, and files the relocation
    # must leave alone.
    writeFile(prefix / "bin/pod2man", ShippedProgram)
    writeFile(prefix / "bin/warning-program", "#!/usr/bin/perl -w\n1;\n")
    writeFile(prefix / "bin/other-interpreter", "#!/usr/bin/perl5.38\n1;\n")
    writeFile(prefix / "bin/shell-program", "#!/bin/sh\nexit 0\n")
    for program in ["pod2man", "warning-program", "other-interpreter",
                    "shell-program"]:
      setFilePermissions(prefix / "bin" / program,
        {fpUserRead, fpUserWrite, fpUserExec})
    if layout == "missing-interpreter":
      removeFile(prefix / "bin/perl.real")
    # One tree per distribution, holding a file named after it and the
    # entry module it carries, if any.
    for distribution in PerlWithModulesDistributions:
      let tree = trees / distribution
      createDir(tree)
      writeFile(tree / (distribution & ".marker"), distribution & "\n")
    createDir(trees / "perl-moo/Moo")
    writeFile(trees / "perl-moo/Moo.pm", "package Moo; 1;\n")
    writeFile(trees / "perl-moo/Moo/Role.pm", "package Moo::Role; 1;\n")
    if layout != "missing-entry-module":
      createDir(trees / "perl-path-tiny/Path")
      writeFile(trees / "perl-path-tiny/Path/Tiny.pm",
        "package Path::Tiny; 1;\n")
    writeFile(trees / "perl-template-toolkit/Template.pm",
      "package Template; 1;\n")
    if layout == "core-clash":
      writeFile(trees / "perl-appconfig/strict.pm", "package strict; 2;\n")
    if layout == "distribution-clash":
      createDir(trees / "perl-role-tiny/Moo")
      writeFile(trees / "perl-role-tiny/Moo/Role.pm", "package Moo::Role; 2;\n")
    for distribution in PerlWithModulesDistributions:
      let command = tools / distribution
      writeFile(command, "#!" & shellPath & "\nprintf '%s\\n' " &
        quoteShell(trees / distribution) & "\n")
      setFilePermissions(command, {fpUserRead, fpUserWrite, fpUserExec})
    let oldPath = getEnv("PATH")
    let hadRoot = existsEnv("REPRO_FROM_SOURCE_ROOT")
    let oldRoot = getEnv("REPRO_FROM_SOURCE_ROOT")
    putEnv("PATH", tools & PathSep & oldPath)
    putEnv("REPRO_FROM_SOURCE_ROOT", sourceRoot)
    defer:
      putEnv("PATH", oldPath)
      if hadRoot: putEnv("REPRO_FROM_SOURCE_ROOT", oldRoot)
      else: delEnv("REPRO_FROM_SOURCE_ROOT")
      removeDir(root)
    resetDslPortShellStateForPackage("perlWithModulesSource")
    buildPerlWithModulesSourcePackage()
    let actions = registeredShellActions("perlWithModulesSource")
    doAssert actions.len == PerlWithModulesDistributions.len + 5
    for action in actions:
      let command = dslPortSubstituteShellPlaceholders(
        action.command, "", root / "unused", outDir)
      let execution = uncontrolledExecCmdEx(quoteShellCommand(
        @[shellPath, "-ec", command]), workingDir = root)
      result.code = execution.exitCode
      result.diagnostic = execution.output
      if result.code != 0:
        break
    let library = outDir / "lib/perl5/5.40.0"
    result.interpreterCopied = fileExists(outDir / "bin/perl")
    result.interpreterRan = fileExists(ranMarker)
    result.modules = true
    for distribution in PerlWithModulesDistributions:
      result.modules = result.modules and
        fileExists(library / (distribution & ".marker"))
    for module in PerlWithModulesEntryModules:
      result.modules = result.modules and fileExists(library / module)
    result.staleRemoved = not fileExists(outDir / "old-file")
    result.stampPreserved = fileExists(outDir / ".stamps/keep")
    result.aliasPresent = symlinkExists(outDir / "bin/perl-with-modules") and
      expandSymlink(outDir / "bin/perl-with-modules") == "perl"
    result.coreKept = layout != "core-clash" or
      not fileExists(library / "strict.pm") or
      readFile(library / "strict.pm") == "package strict; 1;\n"
    if result.code == 0:
      result.programRelocated = readFile(outDir / "bin/pod2man") ==
        RelocationPreamble & ShippedProgram.replace("#!/usr/bin/perl\n",
        "#!perl\n")
      result.switchesKept = readFile(outDir / "bin/warning-program") ==
        RelocationPreamble & "#!perl -w\n1;\n"
      result.othersUntouched =
        readFile(outDir / "bin/other-interpreter") ==
          "#!/usr/bin/perl5.38\n1;\n" and
        readFile(outDir / "bin/shell-program") == "#!/bin/sh\nexit 0\n" and
        readFile(outDir / "bin/perl.real") == readFile(prefix / "bin/perl.real")
      result.outDir = outDir
      result.scriptWritten = not symlinkExists(outDir / "bin/perl") and
        readFile(outDir / "bin/perl") ==
          PerlInterpreterScript.join("\n") & "\n" and
        fpUserExec in getFilePermissions(outDir / "bin/perl")
      # `bin/perl` runs the `perl.real` beside it: replace that with one that
      # reports what it was given, and run `bin/perl` and its alias by path
      # from an unrelated directory.
      writeFile(outDir / "bin/perl.real", "#!" & shellPath &
        "\nprintf '%s|' \"$PERL5LIB\" \"$LD_LIBRARY_PATH\" \"$@\"\n")
      let script = uncontrolledExecCmdEx(quoteShellCommand(
        @["env", "-u", "LD_LIBRARY_PATH", "PERL5LIB=/earlier lib",
          outDir / "bin/perl", "first arg", "second"]), workingDir = trees)
      result.scriptRuns = script.output.strip(leading = false, chars = {'\n'})
      let alias = uncontrolledExecCmdEx(quoteShellCommand(
        @["env", "-u", "PERL5LIB", "LD_LIBRARY_PATH=/earlier libs",
          outDir / "bin/perl-with-modules", "-e", "1"]), workingDir = trees)
      result.aliasRuns = alias.output.strip(leading = false, chars = {'\n'})
      # A relocated program runs the `perl` beside it: replace that with
      # one that reports its arguments, and run the program by its path
      # from an unrelated directory.
      writeFile(outDir / "bin/perl", "#!" & shellPath &
        "\nprintf '%s|' \"$@\"\n")
      let ran = uncontrolledExecCmdEx(quoteShellCommand(
        @[outDir / "bin/pod2man", "first arg", "second"]), workingDir = trees)
      # `execCmdEx` ends the captured output with a newline the program
      # did not write.
      result.programRuns = ran.output.strip(leading = false, chars = {'\n'})

suite "perlWithModulesSource recipe":
  test "the copied interpreter is a package input, not a tool that runs":
    for dep in PerlWithModulesBuildDeps:
      check dep in registeredBuildDeps("perlWithModulesSource")
      check dep notin registeredAuthoredNativeBuildDeps("perlWithModulesSource")

  test "declares every distribution and every tool the assembly runs":
    let nativeDeps = registeredAuthoredNativeBuildDeps("perlWithModulesSource")
    check nativeDeps == @PerlWithModulesDistributions & @PerlWithModulesTools
    for tool in ["sh", "mkdir", "find", "rm", "cp", "chmod", "sed", "ln"]:
      check tool in PerlWithModulesTools

  test "carries Moo, Path::Tiny and Template Toolkit with their closure":
    for distribution in ["perl-moo", "perl-class-method-modifiers",
                         "perl-role-tiny", "perl-sub-quote", "perl-path-tiny",
                         "perl-template-toolkit", "perl-appconfig"]:
      check distribution in PerlWithModulesDistributions
    check PerlWithModulesEntryModules == ["Moo.pm", "Path/Tiny.pm",
      "Template.pm"]
    check registeredRuntimeDeps("perlWithModulesSource").len == 0

  test "the package exports the assembled interpreter":
    let artifacts = registeredArtifacts("perlWithModulesSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "perl-with-modules"
    check artifacts[0].kind == dakExecutable

  test "the version is the interpreter's":
    let versions = registeredVersions("perlWithModulesSource")
    check versions.len == 1
    check versions[0].version == PerlWithModulesVersion
    check registeredFetchSpec("perlWithModulesSource").url.len == 0

  when defined(reproProviderMode) and defined(linux):
    test "assembles the source interpreter and every tree without running Perl":
      let assembled = assembleFixture("plain")
      check assembled.code == 0
      check assembled.interpreterCopied
      check not assembled.interpreterRan
      check assembled.modules
      check assembled.staleRemoved
      check assembled.stampPreserved
      check assembled.aliasPresent

    test "bin/perl puts lib/perl5 alone on PERL5LIB and runs perl.real":
      # Perl adds `5.40.0` and `5.40.0/x86_64-linux` under that entry
      # itself; a Perl of another version that a build starts below this
      # one adds neither.
      let assembled = assembleFixture("plain")
      check assembled.code == 0
      check assembled.scriptWritten
      check not assembled.interpreterRan
      let prefix = assembled.outDir
      check assembled.scriptRuns == prefix & "/lib/perl5:/earlier lib|" &
        prefix & "/lib|first arg|second|"
      check assembled.aliasRuns == prefix & "/lib/perl5|" & prefix &
        "/lib:/earlier libs|-e|1|"
      check "5.40.0" notin assembled.scriptRuns
      check "x86_64-linux" notin assembled.scriptRuns

    test "programs installed for /usr/bin/perl run the perl beside them":
      let assembled = assembleFixture("plain")
      check assembled.code == 0
      check assembled.programRelocated
      check assembled.switchesKept
      check assembled.othersUntouched
      check not assembled.interpreterRan
      check assembled.programRuns.startsWith("-x|")
      check assembled.programRuns.endsWith("/bin/pod2man|first arg|second|")

    test "refuses a distribution that would replace a core module":
      let assembled = assembleFixture("core-clash")
      check assembled.code != 0
      check "perl-appconfig: would replace files already in the Perl library" in
        assembled.diagnostic
      check "./strict.pm" in assembled.diagnostic
      check assembled.coreKept
      check not assembled.interpreterRan

    test "refuses two distributions that ship the same file":
      let assembled = assembleFixture("distribution-clash")
      check assembled.code != 0
      check "would replace files already in the Perl library" in
        assembled.diagnostic
      check "./Moo/Role.pm" in assembled.diagnostic

    test "refuses a prefix with no core library":
      let assembled = assembleFixture("no-core-library")
      check assembled.code != 0
      check "expected one Perl core library directory" in assembled.diagnostic

    test "refuses a prefix with two core libraries":
      let assembled = assembleFixture("two-core-libraries")
      check assembled.code != 0
      check "expected one Perl core library directory" in assembled.diagnostic

    test "fails when an entry module is missing":
      let assembled = assembleFixture("missing-entry-module")
      check assembled.code != 0
      check "Path/Tiny.pm is missing from the assembled Perl library" in
        assembled.diagnostic

    test "a missing source interpreter never clears the old output":
      let assembled = assembleFixture("missing-interpreter")
      check assembled.code != 0
      check "source Perl interpreter missing" in assembled.diagnostic
      check not assembled.staleRemoved
      check assembled.stampPreserved
