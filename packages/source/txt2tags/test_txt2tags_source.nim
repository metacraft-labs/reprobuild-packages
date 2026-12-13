## The `txt2tags` recipe: the PyPI sdist of txt2tags 3.9, its one module
## copied into place, with a launcher for the `txt2tags` console script.

import std/[options, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

when defined(posix):
  import ../python_launcher_links

const
  ## Enough of the sdist for the recipe's actions.
  Txt2tagsStub = {
    "txt2tags.py": "import sys\n" &
      "def exec_command_line():\n" &
      "    print('stub txt2tags', *sys.argv[1:])\n" &
      "    return 0\n",
  }

when defined(posix):
  proc runTxt2tags(pythonPath = none(string); via = lvLinkChain;
               rewrite: proc (launcher: string): string = nil;
               modules: openArray[string] = ["sitecustomize.py"];
               installCopy = "";
               buildTreeModules: openArray[string] = [];
               besideModules: openArray[string] = []): LauncherRun =
    resetDslPortShellStateForPackage("txt2tagsSource")
    buildTxt2tagsSourcePackage()
    runLauncher("txt2tagsSource", "txt2tags", Txt2tagsStub, modules, ["--version"],
      pythonPath = pythonPath, rewrite = rewrite, via = via,
      installCopy = installCopy, buildTreeModules = buildTreeModules,
      besideModules = besideModules)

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
    let expected = @[
      "#!/bin/sh",
      "case $0 in */*) ;; *) exit 127 ;; esac",
      "LAUNCHER_SELF=$(readlink -f -- \"$0\") || exit 127",
      "[ -f \"$LAUNCHER_SELF\" ] || exit 127",
      "case $LAUNCHER_SELF in */bin/txt2tags) ;; *) exit 127 ;; esac",
      "MODULE_ROOT=${LAUNCHER_SELF%/bin/txt2tags}/share/python-modules",
      "case $MODULE_ROOT in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
      "[ -f \"$MODULE_ROOT/txt2tags.py\" ] || exit 127",
      "[ \"$MODULE_ROOT/../../bin/txt2tags\" -ef \"$LAUNCHER_SELF\" ] || exit 127",
      "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)",
      "LAUNCHER_PYTHONPATH=$MODULE_ROOT$CALLER_PYTHONPATH",
      "case $LAUNCHER_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac",
      "PYTHONPATH=\"$LAUNCHER_PYTHONPATH\" exec python3 -P -c \"import sys; sys.path[:] = [p for p in sys.path if p]; del sys.argv[0]; from txt2tags import exec_command_line as main; sys.exit(main())\" txt2tags \"$@\"",
    ]
    check launcher == "printf '%s\\n' " & expected.mapIt("'" & it & "'").join(" ") &
      " > $out/bin/txt2tags && chmod +x $out/bin/txt2tags"
    check "dirname" notin launcher
    check "${PYTHONPATH:+" notin launcher

  test "needs python3 3.11 or newer and readlink at run time":
    check registeredRuntimeDeps("txt2tagsSource") ==
      @["python3 >=3.11", "readlink"]

  when defined(posix):
    test "through a profile-style link, the launcher runs with its own root":
      for callerPath in [none(string), some("/nonexistent"),
                         some(":/nonexistent"), some("/nonexistent:"),
                         some("::")]:
        checkpoint "PYTHONPATH=" & $callerPath
        let run = runTxt2tags(pythonPath = callerPath)
        check run.built
        check run.code == 0
        check "stub txt2tags --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

    test "started directly, the launcher runs with its own root":
      let run = runTxt2tags(pythonPath = some(":/nonexistent"), via = lvDirect)
      check run.built
      check run.code == 0
      check "stub txt2tags --version" in run.output
      check run.imported.len == 0

    test "started by name from a bin directory holding only a link to it":
      let run = runTxt2tags(pythonPath = some("/nonexistent"),
        via = lvPathLookup)
      check run.built
      check run.code == 0
      check "stub txt2tags --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started as bash <link>":
      let run = runTxt2tags(pythonPath = some("/nonexistent"), via = lvBashLink)
      check run.built
      check run.code == 0
      check "stub txt2tags --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started by name with no dirname on PATH":
      let run = runTxt2tags(pythonPath = some("/nonexistent"),
        via = lvPathNoDirname)
      check run.built
      check run.code == 0
      check "stub txt2tags --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "a stale or mutable build tree next to an installed launcher is not used":
      # The built tree is copied elsewhere, as the install mirror is; the
      # original stays where it was built, with its modules replaced. The
      # copy, started through a profile link, runs its own root.
      let run = runTxt2tags(pythonPath = some("/nonexistent"),
        installCopy = "mirror/usr",
        buildTreeModules = ["share/python-modules/txt2tags.py"])
      check run.built
      check run.code == 0
      check "stub txt2tags --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started by a bare name, the launcher exits":
      # `sh <name>` and `bash <name>` from the directory holding it give no
      # path to resolve; a tree beside that directory is not used.
      for via in [lvShByName, lvBashByName]:
        checkpoint "via=" & $via
        let run = runTxt2tags(pythonPath = some("/nonexistent"), via = via,
          besideModules = ["share/python-modules/txt2tags.py"])
        check run.built
        check run.code == 127
        check run.imported.len == 0
        if run.code != 127 or run.imported.len > 0:
          echo run.output

    test "a root whose path holds a colon is refused":
      let run = runTxt2tags(pythonPath = some("/nonexistent"),
        installCopy = "co:lon/usr")
      check run.built
      check run.code == 127
      check run.imported.len == 0
      if run.code != 127 or run.imported.len > 0:
        echo run.output

    test "the launcher exits when its root holds no package":
      let run = runTxt2tags(pythonPath = some("/nonexistent"),
        rewrite = proc (launcher: string): string =
          doAssert "-f \"$MODULE_ROOT/txt2tags.py\"" in launcher
          launcher.replace("-f \"$MODULE_ROOT/txt2tags.py\"", "-f \"$MODULE_ROOT/missing.py\""))
      check run.built
      check run.code == 127
      check run.imported.len == 0
      if run.code != 127 or run.imported.len > 0:
        echo run.output

    test "a txt2tags.py module in the working directory is not imported":
      # The launcher's `-P` keeps the working directory off sys.path.
      for via in [lvDirect, lvLinkChain, lvPathLookup]:
        checkpoint "via=" & $via
        let run = runTxt2tags(pythonPath = some("/nonexistent"), via = via,
          modules = ["txt2tags.py", "sitecustomize.py"])
        check run.built
        check run.code == 0
        check "stub txt2tags --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

    test "the caller's other PYTHONPATH entries still reach Python":
      # The control: the working directory, named outright, stays on the
      # path, so the supplied module is imported, and the tests above can
      # fail.
      let run = runTxt2tags(pythonPath = some("/nonexistent:{work}"))
      check run.built
      check run.code == 0
      check run.imported == @["work:sitecustomize.py"]
