## Contract tests for the codespell source recipe: the pin, the installed
## tree, the launcher and the build's own check, and the command it shares
## with the `codespell` interface.

import std/[os, osproc, sequtils, streams, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

import ./repro
import "../../interfaces/codespell/repro" as codespellInterface

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("codespellSource")
  buildCodespellSourcePackage()
  registeredShellActions("codespellSource").mapIt(it.command)

suite "codespellSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("codespellSource")
    check spec.url == CodespellSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/codespell-" & CodespellVersion & ".tar.gz")
    check spec.hashHex == CodespellSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("codespellSource")
    check versions.len == 1
    check versions[0].version == CodespellVersion
    check versions[0].sourceRevision == CodespellVersion
    check versions[0].sourceUrl == CodespellSourceUrl
    check versions[0].sourceRepository == CodespellSourceRepository

  test "declares the interpreter and the copy tools, and no library":
    check registeredAuthoredNativeBuildDeps("codespellSource") ==
      @CodespellNativeBuildDeps
    check registeredBuildDeps("codespellSource").len == 0
    check registeredRuntimeDeps("codespellSource") == @CodespellRuntimeDeps
    # Python 3.11 brings tomllib, which upstream's `toml` extra adds for
    # older interpreters.
    check CodespellRuntimeDeps == ["python3 >=3.11"]
    check CodespellNativeBuildDeps.allIt(not it.startsWith("python-"))

  test "installs the package as upstream's wheel does":
    let commands = buildCommands()
    let tree = "$out/" & CodespellRoot & "/"
    check commands[0] == "rm -rf $out/" & CodespellRoot &
      " $out/bin/codespell && mkdir -p $out/bin $out/" & CodespellRoot
    # codespell_lib carries data/dictionary*.txt and the sdist's _version.py.
    check "cp -a $extracted/codespell_lib $extracted/codespell.egg-info " & tree in
      commands
    # The wheel excludes `codespell_lib.tests*`.
    check "rm -rf $out/" & CodespellRoot & "/codespell_lib/tests" in commands
    check commands.allIt("setup.py" notin it and "pip " notin it)

  test "writes a launcher that runs the console-script entry point":
    let commands = buildCommands()
    check CodespellLauncherCommand in commands
    check "chmod +x $out/bin/codespell" in commands
    check CodespellLauncher.startsWith("#!/bin/sh\n")
    check CodespellLauncher.endsWith("\n")
    # codespell.egg-info: `codespell = codespell_lib:_script_main`. Running
    # it as `python3 -m codespell_lib` would print `usage: __main__.py`.
    check "from codespell_lib import _script_main; sys.exit(_script_main())" in
      CodespellLauncher
    check "sys.argv[0] = \"codespell\"" in CodespellLauncher
    # It runs the tree the build assembled, found relative to itself.
    check ("\"$bin_dir/../" & CodespellRoot & "\"") in CodespellLauncher
    check "PYTHONSAFEPATH=1 PYTHONPATH=\"$root${PYTHONPATH:+:$PYTHONPATH}\" exec python3 -c " in
      CodespellLauncher
    check CodespellLauncher.strip.endsWith("\"$@\"")
    # A consumer's edge may run it with only python3 declared: no
    # `dirname`, the parameter expansion finds the directory.
    check "dirname" notin CodespellLauncher
    check "bin_dir=${0%/*}\n" in CodespellLauncher
    for token in ["$out", "$fetch", "$extracted"]:
      check token notin CodespellLauncher

  test "the launcher command is one line that writes exactly the launcher":
    # The engine runs each command as `set -e; <command>; touch <stamp>`. A
    # heredoc would end on the line that also carries the stamp, swallow
    # it, and leave the build failed with a stray line in the launcher.
    check '\n' notin CodespellLauncherCommand
    check CodespellLauncherCommand.startsWith("printf '%s\\n' ")
    check CodespellLauncherCommand.endsWith(" > $out/bin/codespell")
    let dir = getTempDir() / ("test-codespell-launcher-" & $getCurrentProcessId())
    removeDir(dir)
    createDir(dir / "bin")
    let stamp = dir / "launcher.stamp"
    let script = "set -e; " & CodespellLauncherCommand.replace("$out", dir) &
      "; : > " & quoteShell(stamp)
    let shell = startProcess("sh", args = ["-c", script],
      options = {poUsePath, poStdErrToStdOut})
    let output = shell.outputStream.readAll()
    let status = shell.waitForExit()
    shell.close()
    checkpoint(output)
    check status == 0
    check fileExists(stamp)
    check readFile(dir / "bin" / "codespell") == CodespellLauncher
    removeDir(dir)

  test "byte-compiles the installed tree, reproducibly, once it is final":
    let commands = buildCommands()
    check commands[^2] == CodespellByteCompile
    check CodespellByteCompile.endsWith(
      " -m compileall -q -d " & CodespellRoot & " $out/" & CodespellRoot)
    # Hash-based pyc files, set constants in a fixed order, and recorded
    # source paths that do not name the build directory.
    for setting in ["SOURCE_DATE_EPOCH=315532800 ", "PYTHONHASHSEED=0 ",
                    "PYTHONNOUSERSITE=1 "]:
      check setting in CodespellByteCompile
    check "python3 -m compileall" in CodespellByteCompile
    # The copy and the removal of the test suite come before it, so no
    # bytecode is left for modules the tree does not ship.
    let compileAt = commands.find(CodespellByteCompile)
    check compileAt > commands.find("rm -rf $out/" & CodespellRoot &
      "/codespell_lib/tests")
    for index, command in commands:
      if "cp -a " in command:
        check index < compileAt

  test "checks the assembled codespell before publishing it":
    let commands = buildCommands()
    check commands[^1] == CodespellSelfCheck
    check CodespellVersionReport == CodespellVersion
    check "$out/bin/codespell --version" in CodespellSelfCheck
    check ("= '" & CodespellVersionReport & "'") in CodespellSelfCheck
    for setting in ["PYTHONPATH= ", "PYTHONDONTWRITEBYTECODE=1 ",
                    "PYTHONNOUSERSITE=1 "]:
      check setting in CodespellSelfCheck
    check "exit 1" in CodespellSelfCheck

  test "publishes the codespell interface's command":
    let artifacts = registeredArtifacts("codespellSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "codespell"
    check artifacts[0].kind == dakExecutable
    let canonical = registeredPackages().filterIt(it.packageName == "codespell")
    check canonical.len == 1
    check canonical[0].tarballProvisioning.len == 0
    check canonical[0].nixProvisioning.len == 1
    check canonical[0].nixProvisioning[0].selector == "nixpkgs#codespell"
    check canonical[0].nixProvisioning[0].executablePath == "bin/codespell"
    check canonical[0].nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev
