import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_project_dsl
import ../python_module_fixture
import ./repro

suite "perlSource from-source recipe smoke test":
  test "runtime wrapper carries its private library and module roots":
    let actions = registeredShellActions("perlSource")
    check actions.len >= 2
    check actions[^2].command.contains("perl.real")
    check actions[^2].command.contains("LD_LIBRARY_PATH")
    check actions[^2].command.contains("PERL5LIB")

  test "build validates core module loading through the wrapper":
    let actions = registeredShellActions("perlSource")
    check actions.len >= 1
    check actions[^1].command.contains("-Mstrict")
    check actions[^1].command.contains("source-perl-ok")

  test "Configure searches only the build compiler's library directories":
    let actions = registeredShellActions("perlSource")
    check actions.len >= 1
    let configure = actions[0].command
    check configure.contains("./Configure")
    check configure.contains("gcc -print-search-dirs")
    check configure.contains("-Dplibpth=\"$libdirs\"")
    check configure.contains("-Dlibpth=\"$libdirs\"")
    # Configure ignores an empty -D symbol=; only -U symbol= empties it.
    check configure.contains("-Uloclibpth= ")
    check configure.endsWith("-Ulocincpth=")
    check not configure.contains("-Dloclibpth=")
    check not configure.contains("-Dlocincpth=")

when defined(linux):
  # `env` by its own name: a multi-call coreutils behind a symbolic
  # link reads its applet from argv[0].
  let envProgram = uncontrolledFindExe("env", followSymlinks = false)
  suite "perl launcher":
    proc install(fixture: string): string =
      ## Runs the recipe's launcher step over a fixture `bin/perl` that
      ## reports how it was run; returns `$out`.
      result = fixture / "output prefix"
      writeExecutable(result / "bin/perl", "#!/bin/sh\n" &
        "printf 'real=%s\\nLD=%s\\nP5=%s\\nargs=%s\\n' \"$0\" " &
        "\"$LD_LIBRARY_PATH\" \"$PERL5LIB\" \"$*\"\n")
      createDir(result / "lib")
      let steps = registeredShellActions("perlSource")
      let launcher = steps[^2].command
      doAssert "perl.real" in launcher
      let run = runShellSteps([launcher], fixture / "perl source", result)
      doAssert run.code == 0, run.output

    proc profileWithPlant(fixture, outDir: string): string =
      ## A profile whose `bin/perl` links to the package's, with a
      ## `perl.real` planted beside the link that records that it ran.
      result = fixture / "profile"
      createDir(result / "bin")
      createSymlink(outDir / "bin/perl", result / "bin/perl")
      writeExecutable(result / "bin/perl.real",
        "#!/bin/sh\n: > " & quoteShell(fixture / "planted-ran") & "\n")

    test "runs the package's interpreter through a profile symlink":
      let fixture = newFixtureDir("perl-launcher")
      defer: removeFixtureDir(fixture)
      let outDir = install(fixture)
      let profile = profileWithPlant(fixture, outDir)
      let ran = runProgram([envProgram, "-u", "LD_LIBRARY_PATH", "-u", "PERL5LIB",
        profile / "bin/perl", "-e", "1"], workingDir = fixture)
      let root = expandFilename(outDir)
      check ran.code == 0
      check ran.output == "real=" & root & "/bin/perl.real\n" &
        "LD=" & root & "/lib\n" &
        "P5=" & root & "/lib/perl5/5.40.0:" & root &
          "/lib/perl5/5.40.0/x86_64-linux\n" &
        "args=-e 1\n"
      check not fileExists(fixture / "planted-ran")

    test "the caller's search paths are passed on without empty entries":
      let fixture = newFixtureDir("perl-launcher-paths")
      defer: removeFixtureDir(fixture)
      let outDir = install(fixture)
      let ran = runProgram([envProgram,
        "LD_LIBRARY_PATH=:/caller/lib::/more:", "PERL5LIB=::",
        outDir / "bin/perl"], workingDir = fixture)
      let root = expandFilename(outDir)
      check ran.code == 0
      check "LD=" & root & "/lib:/caller/lib:/more\n" in ran.output
      check "P5=" & root & "/lib/perl5/5.40.0:" & root &
        "/lib/perl5/5.40.0/x86_64-linux\n" in ran.output

    test "a launcher with no interpreter beside it refuses to run":
      let fixture = newFixtureDir("perl-launcher-copy")
      defer: removeFixtureDir(fixture)
      let outDir = install(fixture)
      let copied = fixture / "copied" / "bin"
      createDir(copied)
      copyFileWithPermissions(outDir / "bin/perl", copied / "perl")
      let ran = runProgram([copied / "perl"], workingDir = fixture)
      check ran.code == 127
      check "perl: no installed tree beside" in ran.output

    test "a launcher whose tree's path holds a colon refuses to run":
      # LD_LIBRARY_PATH and PERL5LIB split at `:`, so `.../a::b/...` would
      # put an empty entry, the working directory, on both.
      let fixture = newFixtureDir("perl-launcher-colon")
      defer: removeFixtureDir(fixture)
      let outDir = install(fixture)
      let colon = fixture / "a::b" / "prefix"
      createDir(parentDir(colon))
      copyDirWithPermissions(outDir, colon)
      let ran = runProgram([envProgram, "-u", "LD_LIBRARY_PATH", "-u",
        "PERL5LIB", colon / "bin/perl", "-e", "1"], workingDir = fixture)
      check ran.code == 127
      check "perl: no installed tree beside" in ran.output
      check "real=" notin ran.output

    test "a launcher started by a bare name refuses to run":
      let fixture = newFixtureDir("perl-launcher-bare")
      defer: removeFixtureDir(fixture)
      let outDir = install(fixture)
      let ran = runProgram([shellPath(), "perl", "-e", "1"],
        workingDir = outDir / "bin")
      check ran.code == 127
      check "perl: no installed tree beside" in ran.output
      check "real=" notin ran.output

suite "perlSource declarations":
  test "declares what the launcher runs":
    check registeredRuntimeDeps("perlSource") == @["readlink"]
