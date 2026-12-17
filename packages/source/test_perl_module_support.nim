import std/[os, strutils, unittest]

import repro_core/ambient_execution
import ./perl_module_support
import ./python_module_fixture

suite "perl_module_support shared steps":
  test "module search paths join each dependency's printed closure":
    check perlModuleSearchPath([]) == ""
    check perlModuleSearchPath(["perl-a", "perl-b"]) == "$(perl-a):$(perl-b)"

  test "every step fails fast, never prompts, and sees its dependencies":
    let bare = perlEnvPrefix([])
    check bare.startsWith("set -e; ")
    check "PERL_MM_USE_DEFAULT=1" in bare
    check "PERL_AUTOINSTALL=--skipdeps" in bare
    check "PERL5LIB" notin bare
    let withDeps = perlEnvPrefix(["perl-run"], ["perl-build"])
    check withDeps.find("perl_dep_out=$(perl-build)") <
      withDeps.find("perl_dep_out=$(perl-run)")
    check "export PERL5LIB=\"$perl_search_path\"; " in withDeps

  test "configure installs under $out and requires the generated build file":
    let mm = perlConfigureCommand(pbtMakeMaker, ["A=1"])
    check mm.startsWith("perl Makefile.PL INSTALL_BASE=$out ")
    check "NO_PACKLIST=1 NO_PERLLOCAL=1 A=1" in mm
    check mm.endsWith(" && test -f Makefile")
    let mb = perlConfigureCommand(pbtModuleBuild)
    check mb == "perl Build.PL --install_base $out && test -f Build"

  test "build, test and install commands follow the build tool":
    check perlBuildCommand(pbtMakeMaker) == "make"
    check perlBuildCommand(pbtModuleBuild, "code") == "perl Build code"
    check perlTestCommand(pbtMakeMaker) == "make test"
    check perlTestCommand(pbtModuleBuild) == "perl Build test"
    let install = perlInstallCommand(pbtModuleBuild)
    check install.startsWith("perl Build install && rm -rf $out/man")
    check ".packlist" in install
    check "perllocal.pod" in install
    check install.endsWith("mkdir -p $out/" & PerlModuleLibDir)

  test "patches apply once":
    let patch = perlPatchCommand("/r/p.patch")
    check patch.startsWith("if patch -p1 -R --dry-run")
    check "else patch -p1 -f -i \"/r/p.patch\"; fi" in patch

  test "the closure records only the run-time dependencies":
    let closure = perlClosureCommand(["perl-run"])
    check "perl_dep_out=$(perl-run)" in closure
    check "\"${perl_deps#:}\" > $out/" & PerlModuleClosureFile in closure

  test "the search-path command is relocatable":
    let command = perlSearchPathCommand("perl-x")
    check "cat > $out/bin/perl-x <<'REPRO_PERL_EOF'" in command
    check "launcher_self=$(readlink -f -- \"$0\")" in command
    check "printf '%s\\n' \"$PERL_MODULE_PREFIX/lib/perl5$PERL_CLOSURE\"" in
      command
    check command.endsWith("chmod 0755 $out/bin/perl-x")

  test "script wrappers keep the search-path command and run perl from PATH":
    let wrap = perlWrapScriptsCommand(["perl-x"])
    check "[ \"$name\" = \"perl-x\" ] && continue" in wrap
    check "exec perl \"$PERL_MODULE_PREFIX/" & PerlScriptDir &
      "/${0##*/}\" \"$@\"" in wrap
    check "export PERL5LIB=\"$PERL_MODULE_PREFIX/lib/perl5$PERL_CLOSURE" &
      "$CALLER_PERL5LIB\"" in wrap
    check "&& continue" notin perlWrapScriptsCommand()

  test "tool lists name what the generated commands run":
    for tool in ["sh", "mkdir", "rm", "find", "cat", "chmod", "mv", "cp"]:
      check tool in PerlStepTools
    for tool in ["sh", "cat", "readlink"]:
      check tool in PerlWrapperTools
    check "readlink" in PerlModuleDepTools

when defined(linux):
  # `env` by its own name: a multi-call coreutils behind a symbolic
  # link reads its applet from argv[0].
  let envProgram = uncontrolledFindExe("env", followSymlinks = false)

  const FixturePerl = """#!/bin/sh
# Reports how it was run, and a module it would load from the working
# directory. Perl itself skips empty PERL5LIB entries; this reads one as the
# working directory, as an empty entry of other search paths is read and as
# the SEC-755 check reads it.
printf 'P5=%s\nargs=%s\n' "$PERL5LIB" "$*"
rest=$PERL5LIB
while [ -n "$PERL5LIB" ]; do
  dir=${rest%%:*}
  [ -f "${dir:-.}/CwdModule.pm" ] && printf 'loaded=%s\n' "${dir:-.}/CwdModule.pm"
  case $rest in *:*) rest=${rest#*:} ;; *) break ;; esac
done
"""

  suite "perl_module_support installed scripts":
    proc newPlainDir(label: string): string =
      ## A fresh directory with no space in its path: the shared steps
      ## leave `$out` unquoted, as the engine's output paths hold none.
      result = getTempDir() / ("repro-" & label & "-" & $getCurrentProcessId())
      doAssert not dirExists(result)
      createDir(result)

    proc depCommand(fixture, name, output: string): string =
      ## `<fixture>/deps/<name>/bin/<name>`, printing `output`, reached
      ## from the tools directory through a symbolic link; returns its
      ## prefix.
      result = fixture / "deps" / name
      createDir(result / PerlModuleLibDir)
      writeExecutable(result / "bin" / name,
        "#!/bin/sh\nprintf '%s\\n' '" & output & "'\n")
      createDir(fixture / "tools")
      createSymlink(result / "bin" / name, fixture / "tools" / name)

    proc tools(fixture: string): string =
      ## `perl` (the fixture above) and `perl-dep`, a dependency command
      ## that prints its own module root.
      result = fixture / "tools"
      writeExecutable(result / "perl", FixturePerl)
      let dep = fixture / "deps" / "perl-dep"
      discard depCommand(fixture, "perl-dep", dep / PerlModuleLibDir)

    proc install(fixture: string): string =
      ## Runs the steps that record the closure, wrap the scripts and write
      ## `bin/perl-x` over an installed tree with one script, `bin/tool`;
      ## then gives the recorded closure empty entries, as one written
      ## before the checks were; returns `$out`.
      result = fixture / "out"
      writeExecutable(result / "bin/tool", "print 1;\n")
      createDir(result / PerlModuleLibDir)
      let run = runShellSteps([
        "set -e; " & perlClosureCommand(["perl-dep"]),
        perlWrapScriptsCommand(["perl-x"]),
        perlSearchPathCommand("perl-x")],
        fixture / "src", result, [tools(fixture)])
      doAssert run.code == 0, run.output
      let depRoot = expandFilename(fixture / "deps/perl-dep" / PerlModuleLibDir)
      doAssert readFile(result / PerlModuleClosureFile) == depRoot & "\n"
      writeFile(result / PerlModuleClosureFile, "::" & depRoot & ":\n")

    proc profile(fixture, outDir, name: string): string =
      ## `<profile>/bin/<name>`, a symbolic link to the package's.
      result = fixture / "profile dir" / "bin" / name
      createDir(parentDir(result))
      createSymlink(outDir / "bin" / name, result)

    test "an empty PERL5LIB entry and a cwd module are not loaded":
      let fixture = newPlainDir("perl-module-paths")
      defer: removeFixtureDir(fixture)
      let outDir = install(fixture)
      let work = fixture / "work dir"
      writeTree(work, [("CwdModule.pm", "1;\n")])
      let root = expandFilename(outDir)
      let depRoot = expandFilename(fixture / "deps/perl-dep" / PerlModuleLibDir)
      let wrapped = runProgram([envProgram, "PERL5LIB=::/caller:",
        profile(fixture, outDir, "tool"), "a"], [fixture / "tools"],
        workingDir = work)
      check wrapped.code == 0
      check wrapped.output == "P5=" & root & "/lib/perl5:" & depRoot &
        ":/caller\n" & "args=" & root & "/" & PerlScriptDir & "/tool a\n"
      check "loaded=" notin wrapped.output
      # The printed search path, as a consumer puts it on PERL5LIB.
      let printed = runProgram([profile(fixture, outDir, "perl-x")],
        workingDir = work, mergeStderr = false)
      check printed.code == 0
      check printed.output == root & "/lib/perl5:" & depRoot & "\n"

    test "a launcher whose root resolves empty stops with the message":
      let fixture = newPlainDir("perl-module-root")
      defer: removeFixtureDir(fixture)
      let outDir = install(fixture)
      # Run as a `$0` whose directory does not exist, so the root computed
      # from it comes back empty.
      let gone = fixture / "gone dir" / "bin"
      let wrapped = runProgram([envProgram, "REAL=" & outDir / "bin/tool",
        shellPath(), "-c", ". \"$REAL\"", gone / "tool"], [fixture / "tools"],
        workingDir = fixture)
      check wrapped.code == 127
      check "tool: no installed tree beside " & gone / "tool" in wrapped.output
      check "args=" notin wrapped.output
      let printed = runProgram([envProgram, "REAL=" & outDir / "bin/perl-x",
        shellPath(), "-c", ". \"$REAL\"", gone / "perl-x"],
        workingDir = fixture)
      check printed.code == 1
      check "perl-x: no installed tree beside " & gone / "perl-x" in
        printed.output
      check "lib/perl5" notin printed.output

    test "build steps use checked dependency paths without empty entries":
      let fixture = newPlainDir("perl-module-steps")
      defer: removeFixtureDir(fixture)
      let toolDir = tools(fixture)
      let depRoot = expandFilename(fixture / "deps/perl-dep" / PerlModuleLibDir)
      let joined = runShellSteps(["PERL5LIB=:/caller::; " &
        perlEnvPrefix(["perl-dep"]) & "printf 'P5=%s\\n' \"$PERL5LIB\""],
        fixture / "src", fixture / "out", [toolDir])
      check joined.code == 0
      check joined.output == "P5=" & depRoot & ":/caller\n"

    test "build steps refuse a dependency's unchecked module path":
      let fixture = newPlainDir("perl-module-refused")
      defer: removeFixtureDir(fixture)
      let toolDir = tools(fixture)
      let elsewhere = fixture / "elsewhere" / PerlModuleLibDir
      createDir(elsewhere)
      let own = fixture / "deps"
      let cases = [
        ("perl-empty-entry", ":" & own / "perl-empty-entry" / PerlModuleLibDir,
         "printed an empty module path entry"),
        ("perl-relative", PerlModuleLibDir,
         "printed a relative module path entry: " & PerlModuleLibDir),
        ("perl-outside", elsewhere,
         "printed a module path entry outside its prefix")]
      for (name, output, message) in cases:
        discard depCommand(fixture, name, output)
        for step in [perlEnvPrefix([name]) & "echo step-ran",
                     "set -e; " & perlClosureCommand([name]) & "; echo step-ran"]:
          let run = runShellSteps([step], fixture / "src", fixture / "out",
            [toolDir])
          checkpoint name & ": " & run.output
          check run.code != 0
          check name & ": " & message in run.output
          check "step-ran" notin run.output
      writeExecutable(toolDir / "perl-broken", "#!/bin/sh\nexit 1\n")
      let broken = runShellSteps([perlEnvPrefix(["perl-broken", "perl-dep"]) &
        "echo step-ran"], fixture / "src", fixture / "out", [toolDir])
      check broken.code != 0
      check "step-ran" notin broken.output
