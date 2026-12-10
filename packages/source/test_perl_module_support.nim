import std/[strutils, unittest]

import ./perl_module_support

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
    check "export PERL5LIB=\"$(perl-build):$(perl-run)${PERL5LIB:+:$PERL5LIB}\"" in
      withDeps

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
    check "\"$(perl-run)\" > $out/" & PerlModuleClosureFile in closure

  test "the search-path command is relocatable":
    let command = perlSearchPathCommand("perl-x")
    check "cat > $out/bin/perl-x <<'REPRO_PERL_EOF'" in command
    check "prefix=$(CDPATH= cd -- \"$(dirname -- \"$0\")/..\" && pwd)" in command
    check "echo \"$prefix/lib/perl5${closure:+:$closure}\"" in command
    check command.endsWith("chmod 0755 $out/bin/perl-x")

  test "script wrappers keep the search-path command and run perl from PATH":
    let wrap = perlWrapScriptsCommand(["perl-x"])
    check "[ \"$name\" = \"perl-x\" ] && continue" in wrap
    check "exec perl \"$prefix/" & PerlScriptDir & "/${0##*/}\" \"$@\"" in wrap
    check "export PERL5LIB" in wrap
    check "&& continue" notin perlWrapScriptsCommand()

  test "tool lists name what the generated commands run":
    for tool in ["sh", "mkdir", "rm", "find", "cat", "chmod", "mv", "cp"]:
      check tool in PerlStepTools
    for tool in ["sh", "cat", "dirname"]:
      check tool in PerlWrapperTools
