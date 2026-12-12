## The `asciidoc` recipe: the PyPI sdist of asciidoc-py 10.2.1, copied as a
## module tree, with a launcher for the `asciidoc` console script.

import std/[options, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

when defined(posix):
  import ../python_launcher_checks

const
  ## Enough of the sdist for the recipe's actions: the entry point imports
  ## two standard-library modules a launcher's working directory could
  ## shadow.
  AsciidocStub = {
    "asciidoc/__init__.py": "",
    "asciidoc/asciidoc.py": "import random, tempfile\n" &
      "def cli():\n" &
      "    print('stub asciidoc')\n" &
      "    return 0\n",
  }

when defined(posix):
  proc runLauncher(planted: openArray[string];
                   pythonPath = none(string)): PlantedRun =
    resetDslPortShellStateForPackage("asciidocSource")
    buildAsciidocSourcePackage()
    runPlanted("asciidocSource", "asciidoc", AsciidocStub, planted,
      ["--version"], pythonPath = pythonPath)

suite "asciidoc source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("asciidocSource")
    check spec.url == AsciidocSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/asciidoc-" & AsciidocVersion & ".tar.gz")
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "d9f13c285981b3c7eb660d02ca0a2779981e88d48105de81bb40445e60dddb83"
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("asciidocSource")
    check versions.len == 1
    check versions[0].version == AsciidocVersion

  test "copies the package, resources included, without building it":
    check registeredAuthoredNativeBuildDeps("asciidocSource") ==
      @["sh", "mkdir", "cp", "chmod"]
    resetDslPortShellStateForPackage("asciidocSource")
    buildAsciidocSourcePackage()
    let commands = registeredShellActions("asciidocSource").mapIt(it.command)
    check commands.len == 3
    check commands[0] == "mkdir -p $out/bin $out/share/python-modules"
    # The whole package directory: `asciidoc/resources` holds the
    # configuration files, filters and stylesheets the backends read.
    check commands[1] == "cp -a $extracted/asciidoc $out/share/python-modules/"
    for command in commands:
      check "setup.py" notin command
      check "pip " notin command

  test "publishes asciidoc and not a2x":
    let artifacts = registeredArtifacts("asciidocSource")
    check artifacts.mapIt(it.artifactName) == @["asciidoc"]
    check artifacts[0].kind == dakExecutable

  test "the launcher runs upstream's console-script entry point":
    resetDslPortShellStateForPackage("asciidocSource")
    buildAsciidocSourcePackage()
    let launcher = registeredShellActions("asciidocSource")[2].command
    check launcher ==
      "printf '%s\\n' '#!/bin/sh' " &
      "'MODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)' " &
      "'CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
      "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)' " &
      "'PYTHONPATH=\"$MODULE_ROOT$CALLER_PYTHONPATH\" exec python3 -P -c " &
      "\"import sys; sys.path[:] = [p for p in sys.path if p]; del sys.argv[0]; " &
      "from asciidoc.asciidoc import cli as main; sys.exit(main())\" asciidoc \"$@\"' " &
      "> $out/bin/asciidoc && chmod +x $out/bin/asciidoc"
    check "from asciidoc.asciidoc import cli as main" in launcher
    # -P keeps the working directory off sys.path.
    check "exec python3 -P -c" in launcher
    check "sys.path[:] = [p for p in sys.path if p]" in launcher
    check launcher.endsWith(
      "> $out/bin/asciidoc && chmod +x $out/bin/asciidoc")

  test "needs only an interpreter, the first with -P, at run time":
    check registeredRuntimeDeps("asciidocSource") == @["python3 >=3.11"]

  test "the launcher drops the caller's empty PYTHONPATH entries":
    resetDslPortShellStateForPackage("asciidocSource")
    buildAsciidocSourcePackage()
    let launcher = registeredShellActions("asciidocSource").mapIt(it.command)
    check "${PYTHONPATH:+" notin launcher.join("\n")

  when defined(posix):
    test "the launcher imports nothing planted where it is started":
      let run = runLauncher(["random.py", "tempfile.py", "asciidoc/__init__.py", "asciidoc/asciidoc.py"])
      check run.built
      check run.code == 0
      check "stub asciidoc" in run.output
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
