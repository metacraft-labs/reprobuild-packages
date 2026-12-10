## Contract tests for the yamllint source recipe: the pin, the library
## recipes it bundles, the launcher and the build's own check, and the
## command it shares with the `yamllint` interface.

import std/[os, osproc, sequtils, streams, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

import ./repro
import "../python-pyyaml/repro" as pyyamlRecipe
import "../python-pathspec/repro" as pathspecRecipe
import "../../interfaces/yamllint/repro" as yamllintInterface

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("yamllintSource")
  buildYamllintSourcePackage()
  registeredShellActions("yamllintSource").mapIt(it.command)

proc copyFromModuleRoot(commands: seq[string]; helper, variable: string): string =
  ## The one build step that copies from a library recipe's module root.
  let hits = commands.filterIt(
    it.startsWith(variable & "=$(" & helper & ") && cp -a "))
  doAssert hits.len == 1, "expected one copy from " & helper
  hits[0]

suite "yamllintSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("yamllintSource")
    check spec.url == YamllintSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/yamllint-" & YamllintVersion & ".tar.gz")
    check spec.hashHex == YamllintSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("yamllintSource")
    check versions.len == 1
    check versions[0].version == YamllintVersion
    check versions[0].sourceRevision == YamllintVersion
    check versions[0].sourceUrl == YamllintSourceUrl
    check versions[0].sourceRepository == YamllintSourceRepository

  test "declares the interpreter, its two libraries and the copy tools":
    check registeredAuthoredNativeBuildDeps("yamllintSource") ==
      @YamllintNativeBuildDeps
    check registeredBuildDeps("yamllintSource").len == 0
    check registeredRuntimeDeps("yamllintSource") == @YamllintRuntimeDeps

  test "the library recipes satisfy yamllint 1.38's requirements":
    # Requires-Dist: pathspec>=1.0.0, pyyaml.
    check "python-pathspec >=1.0.0" in YamllintNativeBuildDeps
    check parseInt(PathspecVersion.split('.')[0]) >= 1
    check "python-pyyaml" in YamllintNativeBuildDeps
    check PyyamlVersion.len > 0

  test "assembles one tree from yamllint and each library's modules and metadata":
    let commands = buildCommands()
    let tree = "$out/" & YamllintRoot & "/"
    check commands[0] == "rm -rf $out/" & YamllintRoot &
      " $out/bin/yamllint && mkdir -p $out/bin $out/" & YamllintRoot
    # The package directory carries the bundled conf/*.yaml presets.
    check "cp -a $extracted/yamllint $extracted/yamllint.egg-info " & tree in
      commands
    let pyyaml = copyFromModuleRoot(commands, "python-pyyaml", "PYYAML_ROOT")
    for entry in PyyamlInstalledEntries:
      check ("\"$PYYAML_ROOT/" & entry & "\"") in pyyaml
    check pyyaml.endsWith(" " & tree)
    let pathspec = copyFromModuleRoot(commands, "python-pathspec", "PATHSPEC_ROOT")
    for entry in PathspecInstalledEntries:
      check ("\"$PATHSPEC_ROOT/" & entry & "\"") in pathspec
    check pathspec.endsWith(" " & tree)
    check commands.allIt("setup.py" notin it and "pip " notin it)

  test "writes a launcher that runs the console-script entry point":
    let commands = buildCommands()
    check YamllintLauncherCommand in commands
    check "chmod +x $out/bin/yamllint" in commands
    check YamllintLauncher.startsWith("#!/bin/sh\n")
    check YamllintLauncher.endsWith("\n")
    # yamllint.egg-info: `yamllint = yamllint.cli:run`.
    check "from yamllint.cli import run; sys.exit(run())" in YamllintLauncher
    check "sys.argv[0] = \"yamllint\"" in YamllintLauncher
    # It runs the tree the build assembled, found relative to itself.
    check ("\"$bin_dir/../" & YamllintRoot & "\"") in YamllintLauncher
    check "PYTHONSAFEPATH=1 PYTHONPATH=\"$root${PYTHONPATH:+:$PYTHONPATH}\" exec python3 -c " in
      YamllintLauncher
    check YamllintLauncher.strip.endsWith("\"$@\"")
    # A consumer's edge may run it with only python3 declared: no
    # `dirname`, the parameter expansion finds the directory.
    check "dirname" notin YamllintLauncher
    check "bin_dir=${0%/*}\n" in YamllintLauncher
    for token in ["$out", "$fetch", "$extracted"]:
      check token notin YamllintLauncher

  test "the launcher command is one line that writes exactly the launcher":
    # The engine runs each command as `set -e; <command>; touch <stamp>`. A
    # heredoc would end on the line that also carries the stamp, swallow
    # it, and leave the build failed with a stray line in the launcher.
    check '\n' notin YamllintLauncherCommand
    check YamllintLauncherCommand.startsWith("printf '%s\\n' ")
    check YamllintLauncherCommand.endsWith(" > $out/bin/yamllint")
    let dir = getTempDir() / ("test-yamllint-launcher-" & $getCurrentProcessId())
    removeDir(dir)
    createDir(dir / "bin")
    let stamp = dir / "launcher.stamp"
    let script = "set -e; " & YamllintLauncherCommand.replace("$out", dir) &
      "; : > " & quoteShell(stamp)
    let shell = startProcess("sh", args = ["-c", script],
      options = {poUsePath, poStdErrToStdOut})
    let output = shell.outputStream.readAll()
    let status = shell.waitForExit()
    shell.close()
    checkpoint(output)
    check status == 0
    check fileExists(stamp)
    check readFile(dir / "bin" / "yamllint") == YamllintLauncher
    removeDir(dir)

  test "byte-compiles the whole tree, reproducibly, once it is assembled":
    let commands = buildCommands()
    check commands[^2] == YamllintByteCompile
    check YamllintByteCompile.endsWith(
      " -m compileall -q -d " & YamllintRoot & " $out/" & YamllintRoot)
    # Hash-based pyc files, set constants in a fixed order, and recorded
    # source paths that do not name the build directory.
    for setting in ["SOURCE_DATE_EPOCH=315532800 ", "PYTHONHASHSEED=0 ",
                    "PYTHONNOUSERSITE=1 "]:
      check setting in YamllintByteCompile
    check "python3 -m compileall" in YamllintByteCompile
    # Every copy into the tree comes before it.
    let compileAt = commands.find(YamllintByteCompile)
    for index, command in commands:
      if "cp -a " in command:
        check index < compileAt

  test "checks the assembled yamllint before publishing it":
    let commands = buildCommands()
    check commands[^1] == YamllintSelfCheck
    check YamllintVersionReport == "yamllint " & YamllintVersion
    check "$out/bin/yamllint --version" in YamllintSelfCheck
    check ("= '" & YamllintVersionReport & "'") in YamllintSelfCheck
    for setting in ["PYTHONPATH= ", "PYTHONDONTWRITEBYTECODE=1 ",
                    "PYTHONNOUSERSITE=1 "]:
      check setting in YamllintSelfCheck
    check "exit 1" in YamllintSelfCheck

  test "publishes the yamllint interface's command":
    let artifacts = registeredArtifacts("yamllintSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "yamllint"
    check artifacts[0].kind == dakExecutable
    let canonical = registeredPackages().filterIt(it.packageName == "yamllint")
    check canonical.len == 1
    check canonical[0].tarballProvisioning.len == 0
    check canonical[0].nixProvisioning.len == 1
    check canonical[0].nixProvisioning[0].selector == "nixpkgs#yamllint"
    check canonical[0].nixProvisioning[0].executablePath == "bin/yamllint"
    check canonical[0].nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev
