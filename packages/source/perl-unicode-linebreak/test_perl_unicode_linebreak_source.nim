import std/[strutils, unittest]

import repro_project_dsl
import ../perl_module_support
import ./repro

suite "perlUnicodeLinebreakSource recipe contract":
  let actions = registeredShellActions("perlUnicodeLinebreakSource")
  const base = 0

  test "configures, builds, tests and installs the CPAN distribution":
    check actions.len == base + 7
    check actions[base].command.contains("perl Makefile.PL INSTALL_BASE=$out")
    check actions[base + 2].command.contains("make test")
    check readConfigurable[bool]("package.perlUnicodeLinebreakSource.runTests")

  test "puts its Perl module dependencies on PERL5LIB":
    check actions[base].command.contains("$(perl-mime-charset)")
    check actions[base + 4].command.contains("$(perl-mime-charset)")
    check actions[base].command.contains("--with-bundled-sombok")
    check actions[base].command.contains("--disable-libthai")

  test "declares the tools its steps and wrappers run":
    let native = registeredNativeBuildDeps("perlUnicodeLinebreakSource")
    for tool in PerlStepTools:
      check tool in native
    let runtime = registeredRuntimeDeps("perlUnicodeLinebreakSource")
    for tool in PerlWrapperTools:
      check tool in runtime

  test "publishes its module search path as a command":
    check actions[^1].command.contains("bin/perl-unicode-linebreak")
    check actions[^1].command.contains("lib/perl5")
