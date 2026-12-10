import std/[strutils, unittest]

import repro_project_dsl
import ../perl_module_support
import ./repro

suite "intltoolSource recipe contract":
  let actions = registeredShellActions("intltoolSource")

  test "patches, configures, builds, checks and installs":
    check actions.len == 8
    check "perl5.26-regex-fixes.patch" in actions[0].command
    check "patch -p1" in actions[0].command
    check "./configure --prefix=/usr" in actions[1].command
    check "make check" in actions[3].command
    check "make DESTDIR=$out/stage install" in actions[4].command
    check readConfigurable[bool]("package.intltoolSource.runTests")

  test "configure and the build see XML::Parser":
    for i in 1 .. 4:
      check "$(perl-xml-parser)" in actions[i].command
    check "perl-xml-parser" in registeredNativeBuildDeps("intltoolSource")
    check "perl-xml-parser" in registeredRuntimeDeps("intltoolSource")

  test "the vendored patch escapes the braces Perl rejects":
    const patch = staticRead("patches/perl5.26-regex-fixes.patch")
    check "+    if ($str =~ /^(.*)\\$\\{?([A-Z_]+)}?(.*)$/)" in patch
    check "intltool-update.in" in patch

  test "intltoolize finds its data next to itself":
    check actions[5].command == IntltoolRelocatePrefix
    check "dirname" in IntltoolRelocatePrefix

  test "the Perl scripts run behind wrappers with XML::Parser on PERL5LIB":
    check "$(perl-xml-parser)" in actions[6].command
    check PerlModuleClosureFile in actions[6].command
    check "[ \"$name\" = \"intltoolize\" ] && continue" in actions[7].command
    check PerlScriptDir in actions[7].command

  test "exports the five commands and declares its tools":
    var names: seq[string] = @[]
    for artifact in registeredArtifacts("intltoolSource"):
      names.add(artifact.artifactName)
    check "intltoolize" in names
    for script in IntltoolPerlScripts:
      check script in names
    let native = registeredNativeBuildDeps("intltoolSource")
    for tool in PerlStepTools:
      check tool in native
    for tool in ["make", "patch", "sed", "grep"]:
      check tool in native
    let runtime = registeredRuntimeDeps("intltoolSource")
    check "gettext" in runtime
    for tool in PerlWrapperTools:
      check tool in runtime
