## The `python-docutils` recipe: the PyPI sdist of Docutils 0.23.1, copied
## as a module tree, with a launcher per upstream console script.

import std/[options, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

when defined(posix):
  import ../python_launcher_checks

const
  ## Enough of the sdist for the recipe's actions: the entry point imports
  ## two standard-library modules a launcher's working directory could
  ## shadow.
  DocutilsStub = {
    "docutils/__init__.py": "",
    "docutils/core.py": "import random, tempfile\n" &
      "def rst2man():\n" &
      "    print('stub rst2man')\n" &
      "    return 0\n",
  }

when defined(posix):
  proc runLauncher(planted: openArray[string];
                   pythonPath = none(string)): PlantedRun =
    resetDslPortShellStateForPackage("pythonDocutilsSource")
    buildPythonDocutilsSourcePackage()
    runPlanted("pythonDocutilsSource", "rst2man", DocutilsStub, planted,
      ["--version"], pythonPath = pythonPath)

suite "python-docutils source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonDocutilsSource")
    check spec.url == DocutilsSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/docutils-" & DocutilsVersion & ".tar.gz")
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "8a83ac8810e41228b6f20e96a183abd2460a1757f78e2603e3d4b31fe7d29622"
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonDocutilsSource")
    check versions.len == 1
    check versions[0].version == DocutilsVersion

  test "copies the package without a packaging frontend or compiler":
    let tools = registeredAuthoredNativeBuildDeps("pythonDocutilsSource")
    check tools == @["sh", "mkdir", "cp", "chmod"]
    resetDslPortShellStateForPackage("pythonDocutilsSource")
    buildPythonDocutilsSourcePackage()
    let commands =
      registeredShellActions("pythonDocutilsSource").mapIt(it.command)
    check "cp -a $extracted/docutils $out/share/python-modules/" in commands
    for command in commands:
      check "setup.py" notin command
      check "pip " notin command
      check "flit" notin command

  test "publishes the module root and every upstream console script":
    let names = registeredArtifacts("pythonDocutilsSource").mapIt(it.artifactName)
    check names.len == DocutilsConsoleScripts.len + 1
    check "python-docutils" in names
    for (command, _, _) in DocutilsConsoleScripts:
      check command in names
    for artifact in registeredArtifacts("pythonDocutilsSource"):
      check artifact.kind == dakExecutable

  test "each launcher runs its entry point with the python3 on PATH":
    resetDslPortShellStateForPackage("pythonDocutilsSource")
    buildPythonDocutilsSourcePackage()
    let commands =
      registeredShellActions("pythonDocutilsSource").mapIt(it.command)
    for (command, module, entry) in DocutilsConsoleScripts:
      let launcher = docutilsLauncher(command, module, entry)
      check launcher in commands
      check ("from " & module & " import " & entry & " as main") in launcher
      check launcher.endsWith("> $out/bin/" & command &
        " && chmod +x $out/bin/" & command)
      # -P keeps the working directory off sys.path.
      check "exec python3 -P -c" in launcher
      # A `docutils` directory in the working directory must not shadow
      # the installed package.
      check "sys.path[:] = [p for p in sys.path if p]" in launcher
    check docutilsLauncher("rst2man", "docutils.core", "rst2man") ==
      "printf '%s\\n' '#!/bin/sh' " &
      "'MODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)' " &
      "'CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
      "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)' " &
      "'PYTHONPATH=\"$MODULE_ROOT$CALLER_PYTHONPATH\" exec python3 -P -c " &
      "\"import sys; sys.path[:] = [p for p in sys.path if p]; del sys.argv[0]; " &
      "from docutils.core import rst2man as main; sys.exit(main())\" rst2man \"$@\"' " &
      "> $out/bin/rst2man && chmod +x $out/bin/rst2man"

  test "needs the first interpreter with -P at run time":
    check registeredRuntimeDeps("pythonDocutilsSource") == @["python3 >=3.11"]

  test "the launcher drops the caller's empty PYTHONPATH entries":
    resetDslPortShellStateForPackage("pythonDocutilsSource")
    buildPythonDocutilsSourcePackage()
    let launcher = registeredShellActions("pythonDocutilsSource").mapIt(it.command)
    check "${PYTHONPATH:+" notin launcher.join("\n")

  when defined(posix):
    test "the launcher imports nothing planted where it is started":
      let run = runLauncher(["random.py", "tempfile.py", "docutils/__init__.py", "docutils/core.py"])
      check run.built
      check run.code == 0
      check "stub rst2man" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "an empty entry in the caller's PYTHONPATH imports nothing planted":
      # A leading, trailing or doubled `:` stands for the working directory,
      # ahead of the standard library; the launcher drops such entries.
      for callerPath in [":", "::", ":/nonexistent", "/nonexistent:",
                         "/nonexistent::/nonexistent"]:
        checkpoint "PYTHONPATH=" & callerPath
        let run = runLauncher(["random.py", "tempfile.py"],
          pythonPath = some(callerPath))
        check run.built
        check run.code == 0
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

    test "the caller's other PYTHONPATH entries still reach Python":
      # The control: the working directory, named outright, stays on the
      # path, so its plants are imported, and the test above can fail.
      let run = runLauncher(["random.py", "tempfile.py"],
        pythonPath = some("/nonexistent::{work}"))
      check run.built
      check run.code == 0
      check run.imported == @["random.py", "tempfile.py"]
