import std/[strutils, unittest]

import repro_project_dsl
import ../perl_module_support
import ./repro

suite "po4aSource recipe contract":
  let actions = registeredShellActions("po4aSource")

  test "patches, then builds only the code with Module::Build":
    check actions.len == 6
    check "gettext-1.0-msginit-compat.patch" in actions[0].command
    check "perl Build.PL --install_base $out" in actions[1].command
    check actions[2].command.endsWith("perl Build code")
    check "perl Build install" in actions[3].command

  test "tests are off by default and the steps skip them":
    check not readConfigurable[bool]("package.po4aSource.runTests")
    for action in actions:
      check "perl Build test" notin action.command

  test "the vendored patch removes the empty msginit target first":
    const patch = staticRead("patches/gettext-1.0-msginit-compat.patch")
    check "+                unlink $outfile if ( -e $outfile && -z $outfile );" in patch

  test "every po4a module dependency reaches PERL5LIB and the wrappers":
    for dep in Po4aModuleDeps:
      check "$(" & dep & ")" in actions[1].command
      check "$(" & dep & ")" in actions[4].command
      check dep in registeredRuntimeDeps("po4aSource")
      check dep in registeredNativeBuildDeps("po4aSource")
    check "$(perl-module-build)" in actions[1].command
    check "$(perl-module-build)" notin actions[4].command

  test "wraps every script and publishes no search-path command":
    check PerlScriptDir in actions[5].command
    check "&& continue" notin actions[5].command

  test "exports the po4a commands and declares its tools":
    var names: seq[string] = @[]
    for artifact in registeredArtifacts("po4aSource"):
      names.add(artifact.artifactName)
    for command in ["po4a", "po4a-gettextize", "po4a-updatepo",
                    "po4a-translate", "po4a-normalize", "msguntypot"]:
      check command in names
    let native = registeredNativeBuildDeps("po4aSource")
    for tool in PerlStepTools:
      check tool in native
    let runtime = registeredRuntimeDeps("po4aSource")
    check "gettext" in runtime
    for tool in PerlWrapperTools:
      check tool in runtime
