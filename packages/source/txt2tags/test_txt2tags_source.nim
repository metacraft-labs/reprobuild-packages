## The `txt2tags` recipe: the PyPI sdist of txt2tags 3.9, its one module
## copied into place, with a launcher for the `txt2tags` console script.

import std/[options, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

when defined(posix):
  import ../python_launcher_checks

const
  ## Enough of the sdist for the recipe's actions: the entry point imports
  ## two standard-library modules a launcher's working directory could
  ## shadow.
  Txt2tagsStub = {
    "txt2tags.py": "import random, tempfile\n" &
      "def exec_command_line():\n" &
      "    print('stub txt2tags')\n" &
      "    return 0\n",
  }

when defined(posix):
  proc runLauncher(planted: openArray[string];
                   pythonPath = none(string)): PlantedRun =
    resetDslPortShellStateForPackage("txt2tagsSource")
    buildTxt2tagsSourcePackage()
    runPlanted("txt2tagsSource", "txt2tags", Txt2tagsStub, planted,
      ["--version"], pythonPath = pythonPath)

suite "txt2tags source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("txt2tagsSource")
    check spec.url == Txt2tagsSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/txt2tags-" & Txt2tagsVersion & ".tar.gz")
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "7e4244db6a63aaa58fc17fa4cdec62b6fb89cc41d3a00ba4edaffa37f27d6746"
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("txt2tagsSource")
    check versions.len == 1
    check versions[0].version == Txt2tagsVersion

  test "copies the module without building it":
    check registeredAuthoredNativeBuildDeps("txt2tagsSource") ==
      @["sh", "mkdir", "cp", "chmod"]
    resetDslPortShellStateForPackage("txt2tagsSource")
    buildTxt2tagsSourcePackage()
    let commands = registeredShellActions("txt2tagsSource").mapIt(it.command)
    check commands.len == 3
    check commands[0] == "mkdir -p $out/bin $out/share/python-modules"
    check commands[1] == "cp -a $extracted/txt2tags.py $out/share/python-modules/"
    for command in commands:
      check "setup.py" notin command
      check "pip " notin command

  test "publishes the txt2tags command":
    let artifacts = registeredArtifacts("txt2tagsSource")
    check artifacts.mapIt(it.artifactName) == @["txt2tags"]
    check artifacts[0].kind == dakExecutable

  test "the launcher runs upstream's console-script entry point":
    resetDslPortShellStateForPackage("txt2tagsSource")
    buildTxt2tagsSourcePackage()
    let launcher = registeredShellActions("txt2tagsSource")[2].command
    check launcher ==
      "printf '%s\\n' '#!/bin/sh' " &
      "'MODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)' " &
      "'CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
      "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)' " &
      "'PYTHONPATH=\"$MODULE_ROOT$CALLER_PYTHONPATH\" exec python3 -P -c " &
      "\"import sys; sys.path[:] = [p for p in sys.path if p]; del sys.argv[0]; " &
      "from txt2tags import exec_command_line as main; sys.exit(main())\" " &
      "txt2tags \"$@\"' > $out/bin/txt2tags && chmod +x $out/bin/txt2tags"
    check "from txt2tags import exec_command_line as main" in launcher
    # -P keeps the working directory off sys.path.
    check "exec python3 -P -c" in launcher
    check "sys.path[:] = [p for p in sys.path if p]" in launcher
    check launcher.endsWith(
      "> $out/bin/txt2tags && chmod +x $out/bin/txt2tags")

  test "needs only an interpreter, the first with -P, at run time":
    check registeredRuntimeDeps("txt2tagsSource") == @["python3 >=3.11"]

  test "the launcher drops the caller's empty PYTHONPATH entries":
    resetDslPortShellStateForPackage("txt2tagsSource")
    buildTxt2tagsSourcePackage()
    let launcher = registeredShellActions("txt2tagsSource").mapIt(it.command)
    check "${PYTHONPATH:+" notin launcher.join("\n")

  when defined(posix):
    test "the launcher imports nothing planted where it is started":
      let run = runLauncher(["random.py", "tempfile.py", "txt2tags.py"])
      check run.built
      check run.code == 0
      check "stub txt2tags" in run.output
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
