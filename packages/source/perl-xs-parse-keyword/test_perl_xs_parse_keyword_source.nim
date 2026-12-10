import std/[strutils, unittest]

import repro_project_dsl
import ../perl_module_support
import ./repro

suite "perlXsParseKeywordSource recipe contract":
  let actions = registeredShellActions("perlXsParseKeywordSource")
  const base = 0

  test "configures, builds, tests and installs the CPAN distribution":
    check actions.len == base + 7
    check actions[base].command.contains("perl Build.PL --install_base $out")
    check actions[base + 2].command.contains("perl Build test")
    check readConfigurable[bool]("package.perlXsParseKeywordSource.runTests")

  test "puts its Perl module dependencies on PERL5LIB":
    check actions[base].command.contains("$(perl-module-build)")
    check actions[base].command.contains("$(perl-extutils-cchecker)")
    check actions[base].command.contains("$(perl-file-sharedir)")
    check actions[base + 4].command.contains("$(perl-file-sharedir)")
    check not actions[base + 4].command.contains("$(perl-module-build)")
    check not actions[base + 4].command.contains("$(perl-extutils-cchecker)")

  test "declares the tools its steps and wrappers run":
    let native = registeredNativeBuildDeps("perlXsParseKeywordSource")
    for tool in PerlStepTools:
      check tool in native
    let runtime = registeredRuntimeDeps("perlXsParseKeywordSource")
    for tool in PerlWrapperTools:
      check tool in runtime

  test "publishes its module search path as a command":
    check actions[^1].command.contains("bin/perl-xs-parse-keyword")
    check actions[^1].command.contains("lib/perl5")
