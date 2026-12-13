## The `python-docutils` recipe: the PyPI sdist of Docutils 0.23.1, copied
## as a module tree, with a launcher per upstream console script.

import std/[options, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

when defined(posix):
  import ../python_launcher_links

const
  ## Enough of the sdist for the recipe's actions.
  DocutilsStub = {
    "docutils/__init__.py": "",
    "docutils/core.py": "import sys\n" &
      "def rst2man():\n" &
      "    print('stub rst2man', *sys.argv[1:])\n" &
      "    return 0\n",
  }

when defined(posix):
  proc runRst2man(pythonPath = none(string); via = lvLinkChain;
               rewrite: proc (launcher: string): string = nil;
               modules: openArray[string] = ["sitecustomize.py"];
               installCopy = "";
               buildTreeModules: openArray[string] = [];
               besideModules: openArray[string] = []): LauncherRun =
    resetDslPortShellStateForPackage("pythonDocutilsSource")
    buildPythonDocutilsSourcePackage()
    runLauncher("pythonDocutilsSource", "rst2man", DocutilsStub, modules, ["--version"],
      pythonPath = pythonPath, rewrite = rewrite, via = via,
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

  test "each launcher runs its entry point with the python3 on PATH":
    resetDslPortShellStateForPackage("pythonDocutilsSource")
    buildPythonDocutilsSourcePackage()
    let commands =
      registeredShellActions("pythonDocutilsSource").mapIt(it.command)
    for (command, module, entry) in DocutilsConsoleScripts:
      let launcher = docutilsLauncher(command, module, entry)
      check launcher in commands
      check ("from " & module & " import " & entry & " as main") in launcher
      check ("case $LAUNCHER_SELF in */bin/" & command &
        ") ;; *) exit 127 ;; esac") in launcher
      check launcher.endsWith("> $out/bin/" & command &
        " && chmod +x $out/bin/" & command)
      check "exec python3 -P -c" in launcher
      check "dirname" notin launcher
      check "${PYTHONPATH:+" notin launcher
    let expected = @[
      "#!/bin/sh",
      "case $0 in */*) ;; *) exit 127 ;; esac",
      "LAUNCHER_SELF=$(readlink -f -- \"$0\") || exit 127",
      "[ -f \"$LAUNCHER_SELF\" ] || exit 127",
      "case $LAUNCHER_SELF in */bin/rst2man) ;; *) exit 127 ;; esac",
      "MODULE_ROOT=${LAUNCHER_SELF%/bin/rst2man}/share/python-modules",
      "case $MODULE_ROOT in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
      "[ -d \"$MODULE_ROOT/docutils\" ] || exit 127",
      "[ \"$MODULE_ROOT/../../bin/rst2man\" -ef \"$LAUNCHER_SELF\" ] || exit 127",
      "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)",
      "LAUNCHER_PYTHONPATH=$MODULE_ROOT$CALLER_PYTHONPATH",
      "case $LAUNCHER_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac",
      "PYTHONPATH=\"$LAUNCHER_PYTHONPATH\" exec python3 -P -c \"import sys; sys.path[:] = [p for p in sys.path if p]; del sys.argv[0]; from docutils.core import rst2man as main; sys.exit(main())\" rst2man \"$@\"",
    ]
    check docutilsLauncher("rst2man", "docutils.core", "rst2man") ==
      "printf '%s\\n' " & expected.mapIt("'" & it & "'").join(" ") &
      " > $out/bin/rst2man && chmod +x $out/bin/rst2man"

  test "python-docutils prints the module root it resolves":
    resetDslPortShellStateForPackage("pythonDocutilsSource")
    buildPythonDocutilsSourcePackage()
    let commands =
      registeredShellActions("pythonDocutilsSource").mapIt(it.command)
    let expected = @[
      "#!/bin/sh",
      "case $0 in */*) ;; *) exit 127 ;; esac",
      "LAUNCHER_SELF=$(readlink -f -- \"$0\") || exit 127",
      "[ -f \"$LAUNCHER_SELF\" ] || exit 127",
      "case $LAUNCHER_SELF in */bin/python-docutils) ;; *) exit 127 ;; esac",
      "MODULE_ROOT=${LAUNCHER_SELF%/bin/python-docutils}/share/python-modules",
      "case $MODULE_ROOT in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
      "[ -d \"$MODULE_ROOT/docutils\" ] || exit 127",
      "[ \"$MODULE_ROOT/../../bin/python-docutils\" -ef \"$LAUNCHER_SELF\" ] || exit 127",
      "echo \"$MODULE_ROOT\"",
    ]
    check ("printf '%s\\n' " & expected.mapIt("'" & it & "'").join(" ") &
      " > $out/bin/python-docutils && chmod +x $out/bin/python-docutils") in commands

  test "needs python3 3.11 or newer and readlink at run time":
    check registeredRuntimeDeps("pythonDocutilsSource") ==
      @["python3 >=3.11", "readlink"]

  when defined(posix):
    test "through a profile-style link, the launcher runs with its own root":
      for callerPath in [none(string), some("/nonexistent"),
                         some(":/nonexistent"), some("/nonexistent:"),
                         some("::")]:
        checkpoint "PYTHONPATH=" & $callerPath
        let run = runRst2man(pythonPath = callerPath)
        check run.built
        check run.code == 0
        check "stub rst2man --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

    test "started directly, the launcher runs with its own root":
      let run = runRst2man(pythonPath = some(":/nonexistent"), via = lvDirect)
      check run.built
      check run.code == 0
      check "stub rst2man --version" in run.output
      check run.imported.len == 0

    test "started by name from a bin directory holding only a link to it":
      let run = runRst2man(pythonPath = some("/nonexistent"),
        via = lvPathLookup)
      check run.built
      check run.code == 0
      check "stub rst2man --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started as bash <link>":
      let run = runRst2man(pythonPath = some("/nonexistent"), via = lvBashLink)
      check run.built
      check run.code == 0
      check "stub rst2man --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started by name with no dirname on PATH":
      let run = runRst2man(pythonPath = some("/nonexistent"),
        via = lvPathNoDirname)
      check run.built
      check run.code == 0
      check "stub rst2man --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "a stale or mutable build tree next to an installed launcher is not used":
      # The built tree is copied elsewhere, as the install mirror is; the
      # original stays where it was built, with its modules replaced. The
      # copy, started through a profile link, runs its own root.
      let run = runRst2man(pythonPath = some("/nonexistent"),
        installCopy = "mirror/usr",
        buildTreeModules = ["share/python-modules/docutils/__init__.py", "share/python-modules/docutils/core.py"])
      check run.built
      check run.code == 0
      check "stub rst2man --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started by a bare name, the launcher exits":
      # `sh <name>` and `bash <name>` from the directory holding it give no
      # path to resolve; a tree beside that directory is not used.
      for via in [lvShByName, lvBashByName]:
        checkpoint "via=" & $via
        let run = runRst2man(pythonPath = some("/nonexistent"), via = via,
          besideModules = ["share/python-modules/docutils/__init__.py", "share/python-modules/docutils/core.py"])
        check run.built
        check run.code == 127
        check run.imported.len == 0
        if run.code != 127 or run.imported.len > 0:
          echo run.output

    test "a root whose path holds a colon is refused":
      let run = runRst2man(pythonPath = some("/nonexistent"),
        installCopy = "co:lon/usr")
      check run.built
      check run.code == 127
      check run.imported.len == 0
      if run.code != 127 or run.imported.len > 0:
        echo run.output

    test "the launcher exits when its root holds no package":
      let run = runRst2man(pythonPath = some("/nonexistent"),
        rewrite = proc (launcher: string): string =
          doAssert "-d \"$MODULE_ROOT/docutils\"" in launcher
          launcher.replace("-d \"$MODULE_ROOT/docutils\"", "-d \"$MODULE_ROOT/missing\""))
      check run.built
      check run.code == 127
      check run.imported.len == 0
      if run.code != 127 or run.imported.len > 0:
        echo run.output

    test "a docutils package in the working directory is not imported":
      # The launcher's `-P` keeps the working directory off sys.path.
      for via in [lvDirect, lvLinkChain, lvPathLookup]:
        checkpoint "via=" & $via
        let run = runRst2man(pythonPath = some("/nonexistent"), via = via,
          modules = ["docutils/__init__.py", "docutils/core.py", "sitecustomize.py"])
        check run.built
        check run.code == 0
        check "stub rst2man --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

    test "the caller's other PYTHONPATH entries still reach Python":
      # The control: the working directory, named outright, stays on the
      # path, so the supplied module is imported, and the tests above can
      # fail.
      let run = runRst2man(pythonPath = some("/nonexistent:{work}"))
      check run.built
      check run.code == 0
      check run.imported == @["work:sitecustomize.py"]
