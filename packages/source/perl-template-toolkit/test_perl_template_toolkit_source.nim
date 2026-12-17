import std/[strutils, unittest]

import repro_project_dsl
import ../perl_module_support
import ./repro

suite "perlTemplateToolkitSource recipe contract":
  let actions = registeredShellActions("perlTemplateToolkitSource")
  const base = 0

  test "configures, builds, tests and installs the CPAN distribution":
    check actions.len == base + 7
    check actions[base].command.contains("perl Makefile.PL INSTALL_BASE=$out")
    check actions[base + 2].command.contains("make test")
    check readConfigurable[bool]("package.perlTemplateToolkitSource.runTests")

  test "runs make with the perl that ran Makefile.PL":
    check actions[base].command.contains("PERL=\"$(command -v perl)\"")
    check actions[base].command.contains("FULLPERL=\"$(command -v perl)\"")

  test "puts its Perl module dependencies on PERL5LIB":
    check actions[base].command.contains("$(perl-appconfig)")
    check actions[base + 4].command.contains("$(perl-appconfig)")

  test "builds the pure-Perl stash and answers the configuration prompts":
    for arg in ["TT_ACCEPT=y", "TT_QUIET=y", "TT_XS_ENABLE=n",
        "TT_XS_DEFAULT=n"]:
      check actions[base].command.contains(arg)

  test "declares the tools its steps and wrappers run":
    let native = registeredNativeBuildDeps("perlTemplateToolkitSource")
    for tool in PerlStepTools:
      check tool in native
    for tool in PerlModuleDepTools:
      check tool in native
    let runtime = registeredRuntimeDeps("perlTemplateToolkitSource")
    for tool in PerlWrapperTools:
      check tool in runtime

  test "publishes its module search path as a command":
    check actions[^1].command.contains("bin/perl-template-toolkit")
    check actions[^1].command.contains("lib/perl5")
