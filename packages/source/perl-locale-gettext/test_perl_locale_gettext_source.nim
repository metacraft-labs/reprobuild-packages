import std/[strutils, unittest]

import repro_project_dsl
import ../perl_module_support
import ./repro

suite "perlLocaleGettextSource recipe contract":
  let actions = registeredShellActions("perlLocaleGettextSource")
  const base = 0

  test "configures, builds, tests and installs the CPAN distribution":
    check actions.len == base + 7
    check actions[base].command.contains("perl Makefile.PL INSTALL_BASE=$out")
    check actions[base + 2].command.contains("make test")
    check readConfigurable[bool]("package.perlLocaleGettextSource.runTests")

  test "puts its Perl module dependencies on PERL5LIB":
    check not actions[base].command.contains("PERL5LIB")
    check actions[base].command.contains("LANG=C")

  test "declares the tools its steps and wrappers run":
    let native = registeredNativeBuildDeps("perlLocaleGettextSource")
    for tool in PerlStepTools:
      check tool in native
    let runtime = registeredRuntimeDeps("perlLocaleGettextSource")
    for tool in PerlWrapperTools:
      check tool in runtime

  test "publishes its module search path as a command":
    check actions[^1].command.contains("bin/perl-locale-gettext")
    check actions[^1].command.contains("lib/perl5")
