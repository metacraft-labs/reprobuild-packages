## The `python-docutils` recipe: the PyPI sdist of Docutils 0.23.1, copied
## as a module tree, with a launcher per upstream console script.

import std/[options, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

when defined(posix):
  import ../python_launcher_links

const
  UpstreamScripts = [
    # `[project.scripts]` of Docutils 0.23.1's pyproject.toml.
    ("docutils", "docutils.__main__", "main"),
    ("rst2html", "docutils.core", "rst2html"),
    ("rst2html4", "docutils.core", "rst2html4"),
    ("rst2html5", "docutils.core", "rst2html5"),
    ("rst2latex", "docutils.core", "rst2latex"),
    ("rst2man", "docutils.core", "rst2man"),
    ("rst2odt", "docutils.core", "rst2odt"),
    ("rst2pseudoxml", "docutils.core", "rst2pseudoxml"),
    ("rst2s5", "docutils.core", "rst2s5"),
    ("rst2xetex", "docutils.core", "rst2xetex"),
    ("rst2xml", "docutils.core", "rst2xml"),
  ]

proc expectedLauncherLines(command, module, entry: string): seq[string] =
  ## The launcher of `command`, written out: it resolves its own path,
  ## checks the module root beside it and runs `python3 -P`.
  @[
    "#!/bin/sh",
    "case $0 in */*) ;; *) exit 127 ;; esac",
    "DOCUTILS_SELF=$(readlink -f -- \"$0\") || exit 127",
    "[ -f \"$DOCUTILS_SELF\" ] || exit 127",
    "case $DOCUTILS_SELF in */bin/" & command & ") ;; *) exit 127 ;; esac",
    "DOCUTILS_ROOT=${DOCUTILS_SELF%/bin/" & command & "}/share/python-modules",
    "case $DOCUTILS_ROOT in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
    "[ -d \"$DOCUTILS_ROOT/docutils\" ] || exit 127",
    "[ \"$DOCUTILS_ROOT/../../bin/" & command &
      "\" -ef \"$DOCUTILS_SELF\" ] || exit 127",
    "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
      "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)",
    "DOCUTILS_PYTHONPATH=$DOCUTILS_ROOT$CALLER_PYTHONPATH",
    "case $DOCUTILS_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac",
    "PYTHONPATH=\"$DOCUTILS_PYTHONPATH\" exec python3 -P -c " &
      "\"import sys; del sys.argv[0]; from " & module & " import " & entry &
      " as main; sys.exit(main())\" " & command & " \"$@\"",
  ]

proc docutilsStub(): seq[(string, string)] =
  ## Enough of the sdist for the install actions: each entry point prints
  ## `stub` and its `sys.argv`.
  var main, core = "import sys\n"
  for (_, module, entry) in UpstreamScripts:
    let function = "def " & entry & "():\n    print('stub', *sys.argv)\n"
    if module == "docutils.__main__": main.add(function)
    else: core.add(function)
  @[("docutils/__init__.py", ""), ("docutils/__main__.py", main),
    ("docutils/core.py", core)]

when defined(posix):
  proc runDocutils(command = "rst2man"; pythonPath = none(string);
                   via = lvLinkChain;
                   rewrite: proc (launcher: string): string = nil;
                   modules: openArray[string] = ["sitecustomize.py"];
                   installCopy = "";
                   buildTreeModules: openArray[string] = [];
                   besideModules: openArray[string] = []): LauncherRun =
    resetDslPortShellStateForPackage("pythonDocutilsSource")
    buildPythonDocutilsSourcePackage()
    runLauncher("pythonDocutilsSource", command, docutilsStub(), modules,
      ["--version"], pythonPath = pythonPath, rewrite = rewrite, via = via,
      installCopy = installCopy, buildTreeModules = buildTreeModules,
      besideModules = besideModules)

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

  test "each launcher resolves its own path and runs python3 -P":
    resetDslPortShellStateForPackage("pythonDocutilsSource")
    buildPythonDocutilsSourcePackage()
    let commands =
      registeredShellActions("pythonDocutilsSource").mapIt(it.command)
    for (command, module, entry) in UpstreamScripts:
      checkpoint command
      let lines = expectedLauncherLines(command, module, entry)
      # One printf argument per line, each in single quotes.
      check ("printf '%s\\n' " & lines.mapIt("'" & it & "'").join(" ") &
        " > $out/bin/" & command & " && chmod +x $out/bin/" & command) in
        commands
      let text = lines.join("\n")
      check "'" notin text
      check "dirname" notin text
      check "$out" notin text
      check "${PYTHONPATH:+" notin text

  when defined(posix):
    test "every launcher runs its upstream entry point":
      for (command, _, _) in UpstreamScripts:
        checkpoint command
        let run = runDocutils(command)
        check run.built
        check run.code == 0
        check ("stub " & command & " --version\n") in run.output
        check run.imported.len == 0

    test "through a profile-style link, a launcher runs with its own root":
      for callerPath in [none(string), some("/nonexistent"),
                         some(":/nonexistent"), some("/nonexistent:"),
                         some("::")]:
        checkpoint "PYTHONPATH=" & $callerPath
        let run = runDocutils(pythonPath = callerPath)
        check run.built
        check run.code == 0
        check "stub rst2man --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

    test "started directly, a launcher runs with its own root":
      let run = runDocutils(pythonPath = some(":/nonexistent"),
        via = lvDirect)
      check run.built
      check run.code == 0
      check "stub rst2man --version" in run.output
      check run.imported.len == 0

    test "started by name from a bin directory holding only a link to it":
      let run = runDocutils(pythonPath = some("/nonexistent"),
        via = lvPathLookup)
      check run.built
      check run.code == 0
      check "stub rst2man --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started as bash <link>":
      let run = runDocutils(pythonPath = some("/nonexistent"),
        via = lvBashLink)
      check run.built
      check run.code == 0
      check "stub rst2man --version" in run.output
      check run.imported.len == 0

    test "started by name with no dirname on PATH":
      let run = runDocutils(pythonPath = some("/nonexistent"),
        via = lvPathNoDirname)
      check run.built
      check run.code == 0
      check "stub rst2man --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "a stale or mutable build tree next to an installed launcher is not used":
      # The built tree is copied elsewhere, as the install mirror is; the
      # original stays where it was built, with its modules replaced.
      let run = runDocutils(pythonPath = some("/nonexistent"),
        installCopy = "mirror/usr", buildTreeModules = [
            "share/python-modules/docutils/__init__.py",
            "share/python-modules/docutils/core.py"])
      check run.built
      check run.code == 0
      check "stub rst2man --version" in run.output
      check run.imported.len == 0

    test "started by a bare name, a launcher exits":
      # `sh rst2man` and `bash rst2man` from the directory holding it give
      # no path to resolve; a tree beside that directory is not used.
      for via in [lvShByName, lvBashByName]:
        checkpoint "via=" & $via
        let run = runDocutils(pythonPath = some("/nonexistent"), via = via,
          besideModules = ["share/python-modules/docutils/__init__.py",
                           "share/python-modules/docutils/core.py"])
        check run.built
        check run.code == 127
        check run.imported.len == 0

    test "a root whose path holds a colon is refused":
      let run = runDocutils(pythonPath = some("/nonexistent"),
        installCopy = "co:lon/usr")
      check run.built
      check run.code == 127
      check run.imported.len == 0

    test "a launcher exits when its root holds no package":
      let run = runDocutils(pythonPath = some("/nonexistent"),
        rewrite = proc (launcher: string): string =
          doAssert "}/share/python-modules" in launcher
          launcher.replace("}/share/python-modules", "}/share/missing"))
      check run.built
      check run.code == 127
      check run.imported.len == 0

    test "the caller's other PYTHONPATH entries still reach Python":
      # The control: the working directory, named outright, stays on the
      # path, so the supplied module is imported, and the tests above can
      # fail.
      let run = runDocutils(pythonPath = some("/nonexistent:{work}"))
      check run.built
      check run.code == 0
      check run.imported == @["work:sitecustomize.py"]

    test "a docutils package in the working directory is not imported":
      # rst2man runs where the documents are; the launcher's -P keeps that
      # directory off sys.path.
      for via in [lvDirect, lvLinkChain, lvPathLookup]:
        checkpoint "via=" & $via
        let run = runDocutils(pythonPath = some("/nonexistent"), via = via,
          modules = ["docutils/__init__.py", "docutils/core.py",
                     "sitecustomize.py"])
        check run.built
        check run.code == 0
        check "stub rst2man --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

  test "needs python3 3.11 or newer and readlink at run time":
    # Upstream supports 3.9; the launchers' -P needs 3.11.
    check registeredRuntimeDeps("pythonDocutilsSource") ==
      @["python3 >=3.11", "readlink"]
