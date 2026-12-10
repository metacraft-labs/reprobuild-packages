import std/[strutils, unittest]

import repro_project_dsl
import ../perl_module_support
import ./repro

suite "perlXmlParserSource recipe contract":
  let actions = registeredShellActions("perlXmlParserSource")
  const base = 0

  test "configures, builds, tests and installs the CPAN distribution":
    check actions.len == base + 7
    check actions[base].command.contains("perl Makefile.PL INSTALL_BASE=$out")
    check actions[base + 2].command.contains("make test")
    check readConfigurable[bool]("package.perlXmlParserSource.runTests")

  test "puts its Perl module dependencies on PERL5LIB":
    check actions[base].command.contains("$(perl-file-sharedir-install)")
    check actions[base].command.contains("$(perl-file-sharedir)")
    check actions[base + 4].command.contains("$(perl-file-sharedir)")
    check not actions[base + 4].command.contains("$(perl-file-sharedir-install)")
    check actions[base].command.contains("EXPATLIBPATH")

  test "links Expat.so with a runpath to the expat library":
    check actions[base].command.contains("-Wl,-rpath,$DEP_EXPAT_PREFIX/lib")
    check actions[base].command.contains("LDDLFLAGS=\"$REPRO_PERL_LDDLFLAGS\"")

  test "declares the tools its steps and wrappers run":
    let native = registeredNativeBuildDeps("perlXmlParserSource")
    for tool in PerlStepTools:
      check tool in native
    let runtime = registeredRuntimeDeps("perlXmlParserSource")
    for tool in PerlWrapperTools:
      check tool in runtime

  test "publishes its module search path as a command":
    check actions[^1].command.contains("bin/perl-xml-parser")
    check actions[^1].command.contains("lib/perl5")
