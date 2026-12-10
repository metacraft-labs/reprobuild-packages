## Contract tests for the flake8 source recipe: the pin, the plugin
## recipes it bundles, the launcher and the build's own check, and the
## command it shares with the standard-library `flake8` interface.

import std/[os, osproc, sequtils, streams, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/packages/flake8 as flake8Interface

import ./repro
import "../python-pyflakes/repro" as pyflakesRecipe
import "../python-pycodestyle/repro" as pycodestyleRecipe
import "../python-mccabe/repro" as mccabeRecipe

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("flake8Source")
  buildFlake8SourcePackage()
  registeredShellActions("flake8Source").mapIt(it.command)

proc copyFromPluginRoot(commands: seq[string]; helper, variable: string): string =
  ## The one build step that copies from a plugin recipe's module root.
  let hits = commands.filterIt(
    it.startsWith(variable & "=$(" & helper & ") && cp -a "))
  doAssert hits.len == 1, "expected one copy from " & helper
  hits[0]

suite "flake8Source source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("flake8Source")
    check spec.url == Flake8SourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/flake8-" & Flake8Version & ".tar.gz")
    check spec.hashHex == Flake8SourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("flake8Source")
    check versions.len == 1
    check versions[0].version == Flake8Version
    check versions[0].sourceRevision == Flake8Version
    check versions[0].sourceUrl == Flake8SourceUrl
    check versions[0].sourceRepository == Flake8SourceRepository

  test "declares the interpreter, the three plugins and the copy tools":
    check registeredAuthoredNativeBuildDeps("flake8Source") ==
      @Flake8NativeBuildDeps
    check registeredBuildDeps("flake8Source").len == 0
    check registeredRuntimeDeps("flake8Source") == @Flake8RuntimeDeps
    for plugin in ["python-pyflakes", "python-pycodestyle", "python-mccabe"]:
      check Flake8NativeBuildDeps.anyIt(it.startsWith(plugin & " "))

  test "the plugin recipes are releases inside flake8 7.5's required ranges":
    # install_requires: pyflakes>=4.1.0,<4.2.0; pycodestyle>=2.15.0,<2.16.0;
    # mccabe>=0.7.0,<0.8.0 -- the ranges the native dependencies spell.
    check "python-pyflakes >=4.1.0 <4.2.0" in Flake8NativeBuildDeps
    check PyflakesVersion.startsWith("4.1.")
    check "python-pycodestyle >=2.15.0 <2.16.0" in Flake8NativeBuildDeps
    check PycodestyleVersion.startsWith("2.15.")
    check "python-mccabe >=0.7.0 <0.8.0" in Flake8NativeBuildDeps
    check MccabeVersion.startsWith("0.7.")
    # The build's check expects exactly these releases, sorted by name.
    check Flake8VersionReport == Flake8Version & " (mccabe: " & MccabeVersion &
      ", pycodestyle: " & PycodestyleVersion & ", pyflakes: " &
      PyflakesVersion & ")"

  test "assembles one tree from flake8 and each plugin's module and metadata":
    let commands = buildCommands()
    let tree = "$out/" & Flake8Root & "/"
    check commands[0] == "rm -rf $out/" & Flake8Root &
      " $out/bin/flake8 && mkdir -p $out/bin $out/" & Flake8Root
    check "cp -a $extracted/src/flake8 $extracted/src/flake8.egg-info " & tree in
      commands
    # What is copied from each plugin root is exactly what that recipe
    # installs there, metadata included.
    let pyflakes = copyFromPluginRoot(commands, "python-pyflakes", "PYFLAKES_ROOT")
    for entry in PyflakesInstalledEntries:
      check ("\"$PYFLAKES_ROOT/" & entry & "\"") in pyflakes
    check pyflakes.endsWith(" " & tree)
    let pycodestyle = copyFromPluginRoot(commands, "python-pycodestyle",
      "PYCODESTYLE_ROOT")
    for entry in PycodestyleInstalledEntries:
      check ("\"$PYCODESTYLE_ROOT/" & entry & "\"") in pycodestyle
    check pycodestyle.endsWith(" " & tree)
    let mccabe = copyFromPluginRoot(commands, "python-mccabe", "MCCABE_ROOT")
    for entry in MccabeInstalledEntries:
      check ("\"$MCCABE_ROOT/" & entry & "\"") in mccabe
    check mccabe.endsWith(" " & tree)
    check commands.allIt("setup.py" notin it and "pip " notin it)

  test "writes a launcher that runs the console-script entry point":
    let commands = buildCommands()
    check Flake8LauncherCommand in commands
    check "chmod +x $out/bin/flake8" in commands
    check Flake8Launcher.startsWith("#!/bin/sh\n")
    check Flake8Launcher.endsWith("\n")
    # flake8.egg-info: `flake8 = flake8.main.cli:main`.
    check "from flake8.main.cli import main; sys.exit(main())" in Flake8Launcher
    check "sys.argv[0] = \"flake8\"" in Flake8Launcher
    # It runs the tree the build assembled, found relative to itself.
    check ("\"$bin_dir/../" & Flake8Root & "\"") in Flake8Launcher
    check "PYTHONSAFEPATH=1 PYTHONPATH=\"$root${PYTHONPATH:+:$PYTHONPATH}\" exec python3 -c " in
      Flake8Launcher
    check Flake8Launcher.strip.endsWith("\"$@\"")
    # A consumer's edge may run it with only python3 declared: no
    # `dirname`, the parameter expansion finds the directory.
    check "dirname" notin Flake8Launcher
    check "bin_dir=${0%/*}\n" in Flake8Launcher
    # The emitter substitutes these tokens in every command, the launcher's
    # text included.
    for token in ["$out", "$fetch", "$extracted"]:
      check token notin Flake8Launcher

  test "the launcher command is one line that writes exactly the launcher":
    # The engine runs each command as `set -e; <command>; touch <stamp>`. A
    # heredoc would end on the line that also carries the stamp, swallow
    # it, and leave the build failed with a stray line in the launcher.
    check '\n' notin Flake8LauncherCommand
    check Flake8LauncherCommand.startsWith("printf '%s\\n' ")
    check Flake8LauncherCommand.endsWith(" > $out/bin/flake8")
    let dir = getTempDir() / ("test-flake8-launcher-" & $getCurrentProcessId())
    removeDir(dir)
    createDir(dir / "bin")
    let stamp = dir / "launcher.stamp"
    let script = "set -e; " & Flake8LauncherCommand.replace("$out", dir) &
      "; : > " & quoteShell(stamp)
    let shell = startProcess("sh", args = ["-c", script],
      options = {poUsePath, poStdErrToStdOut})
    let output = shell.outputStream.readAll()
    let status = shell.waitForExit()
    shell.close()
    checkpoint(output)
    check status == 0
    check fileExists(stamp)
    check readFile(dir / "bin" / "flake8") == Flake8Launcher
    removeDir(dir)

  test "byte-compiles the whole tree, reproducibly, once it is assembled":
    let commands = buildCommands()
    check commands[^2] == Flake8ByteCompile
    check Flake8ByteCompile.endsWith(
      " -m compileall -q -d " & Flake8Root & " $out/" & Flake8Root)
    # Hash-based pyc files, set constants in a fixed order, and recorded
    # source paths that do not name the build directory.
    for setting in ["SOURCE_DATE_EPOCH=315532800 ", "PYTHONHASHSEED=0 ",
                    "PYTHONNOUSERSITE=1 "]:
      check setting in Flake8ByteCompile
    check "python3 -m compileall" in Flake8ByteCompile
    # Every copy into the tree comes before it.
    let compileAt = commands.find(Flake8ByteCompile)
    for index, command in commands:
      if "cp -a " in command:
        check index < compileAt

  test "checks the assembled flake8 before publishing it":
    let commands = buildCommands()
    check commands[^1] == Flake8SelfCheck
    check "$out/bin/flake8 --version" in Flake8SelfCheck
    check ("\"" & Flake8VersionReport & " \"*)") in Flake8SelfCheck
    for setting in ["PYTHONPATH= ", "COLUMNS=200 ", "PYTHONDONTWRITEBYTECODE=1 ",
                    "PYTHONNOUSERSITE=1 "]:
      check setting in Flake8SelfCheck
    check "exit 1" in Flake8SelfCheck

  test "publishes the standard-library flake8 interface's command":
    let artifacts = registeredArtifacts("flake8Source")
    check artifacts.len == 1
    check artifacts[0].artifactName == "flake8"
    check artifacts[0].kind == dakExecutable
    let canonical = registeredPackages().filterIt(it.packageName == "flake8")
    check canonical.len == 1
    check canonical[0].nixProvisioning.len == 1
    check canonical[0].nixProvisioning[0].executablePath == "bin/flake8"
