import std/[strutils, unittest]

import repro_project_dsl
import ../perl_module_support
import ./repro

suite "perlClassMethodModifiersSource recipe contract":
  let actions = registeredShellActions("perlClassMethodModifiersSource")
  const base = 0

  test "configures, builds, tests and installs the CPAN distribution":
    check actions.len == base + 7
    check actions[base].command.contains("perl Makefile.PL INSTALL_BASE=$out")
    check actions[base + 2].command.contains("make test")
    check readConfigurable[bool]("package.perlClassMethodModifiersSource.runTests")

  test "runs make with the perl that ran Makefile.PL":
    check actions[base].command.contains("PERL=\"$(command -v perl)\"")
    check actions[base].command.contains("FULLPERL=\"$(command -v perl)\"")

  test "puts its Perl module dependencies on PERL5LIB":
    check not actions[base].command.contains("PERL5LIB")

  test "declares the tools its steps and wrappers run":
    let native = registeredNativeBuildDeps("perlClassMethodModifiersSource")
    for tool in PerlStepTools:
      check tool in native
    let runtime = registeredRuntimeDeps("perlClassMethodModifiersSource")
    for tool in PerlWrapperTools:
      check tool in runtime

  test "publishes its module search path as a command":
    check actions[^1].command.contains("bin/perl-class-method-modifiers")
    check actions[^1].command.contains("lib/perl5")
