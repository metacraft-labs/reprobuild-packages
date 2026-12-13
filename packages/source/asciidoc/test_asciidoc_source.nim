## The `asciidoc` recipe: the PyPI sdist of asciidoc-py 10.2.1, copied as a
## module tree, with a launcher for the `asciidoc` console script.

import std/[options, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

when defined(posix):
  import ../python_launcher_links

const
  ## Enough of the sdist for the recipe's actions.
  AsciidocStub = {
    "asciidoc/__init__.py": "",
    "asciidoc/asciidoc.py": "import sys\n" &
      "def cli():\n" &
      "    print('stub asciidoc', *sys.argv[1:])\n" &
      "    return 0\n",
  }

when defined(posix):
  proc runAsciidoc(pythonPath = none(string); via = lvLinkChain;
               rewrite: proc (launcher: string): string = nil;
               modules: openArray[string] = ["sitecustomize.py"];
               installCopy = "";
               buildTreeModules: openArray[string] = [];
               besideModules: openArray[string] = []): LauncherRun =
    resetDslPortShellStateForPackage("asciidocSource")
    buildAsciidocSourcePackage()
    runLauncher("asciidocSource", "asciidoc", AsciidocStub, modules, ["--version"],
      pythonPath = pythonPath, rewrite = rewrite, via = via,
      installCopy = installCopy, buildTreeModules = buildTreeModules,
      besideModules = besideModules)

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
    let expected = @[
      "#!/bin/sh",
      "case $0 in */*) ;; *) exit 127 ;; esac",
      "LAUNCHER_SELF=$(readlink -f -- \"$0\") || exit 127",
      "[ -f \"$LAUNCHER_SELF\" ] || exit 127",
      "case $LAUNCHER_SELF in */bin/asciidoc) ;; *) exit 127 ;; esac",
      "MODULE_ROOT=${LAUNCHER_SELF%/bin/asciidoc}/share/python-modules",
      "case $MODULE_ROOT in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
      "[ -d \"$MODULE_ROOT/asciidoc\" ] || exit 127",
      "[ \"$MODULE_ROOT/../../bin/asciidoc\" -ef \"$LAUNCHER_SELF\" ] || exit 127",
      "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)",
      "LAUNCHER_PYTHONPATH=$MODULE_ROOT$CALLER_PYTHONPATH",
      "case $LAUNCHER_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac",
      "PYTHONPATH=\"$LAUNCHER_PYTHONPATH\" exec python3 -P -c \"import sys; sys.path[:] = [p for p in sys.path if p]; del sys.argv[0]; from asciidoc.asciidoc import cli as main; sys.exit(main())\" asciidoc \"$@\"",
    ]
    check launcher == "printf '%s\\n' " & expected.mapIt("'" & it & "'").join(" ") &
      " > $out/bin/asciidoc && chmod +x $out/bin/asciidoc"
    check "dirname" notin launcher
    check "${PYTHONPATH:+" notin launcher

  test "needs python3 3.11 or newer and readlink at run time":
    check registeredRuntimeDeps("asciidocSource") ==
      @["python3 >=3.11", "readlink"]

  when defined(posix):
    test "through a profile-style link, the launcher runs with its own root":
      for callerPath in [none(string), some("/nonexistent"),
                         some(":/nonexistent"), some("/nonexistent:"),
                         some("::")]:
        checkpoint "PYTHONPATH=" & $callerPath
        let run = runAsciidoc(pythonPath = callerPath)
        check run.built
        check run.code == 0
        check "stub asciidoc --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

    test "started directly, the launcher runs with its own root":
      let run = runAsciidoc(pythonPath = some(":/nonexistent"), via = lvDirect)
      check run.built
      check run.code == 0
      check "stub asciidoc --version" in run.output
      check run.imported.len == 0

    test "started by name from a bin directory holding only a link to it":
      let run = runAsciidoc(pythonPath = some("/nonexistent"),
        via = lvPathLookup)
      check run.built
      check run.code == 0
      check "stub asciidoc --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started as bash <link>":
      let run = runAsciidoc(pythonPath = some("/nonexistent"), via = lvBashLink)
      check run.built
      check run.code == 0
      check "stub asciidoc --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started by name with no dirname on PATH":
      let run = runAsciidoc(pythonPath = some("/nonexistent"),
        via = lvPathNoDirname)
      check run.built
      check run.code == 0
      check "stub asciidoc --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "a stale or mutable build tree next to an installed launcher is not used":
      # The built tree is copied elsewhere, as the install mirror is; the
      # original stays where it was built, with its modules replaced. The
      # copy, started through a profile link, runs its own root.
      let run = runAsciidoc(pythonPath = some("/nonexistent"),
        installCopy = "mirror/usr",
        buildTreeModules = ["share/python-modules/asciidoc/__init__.py", "share/python-modules/asciidoc/asciidoc.py"])
      check run.built
      check run.code == 0
      check "stub asciidoc --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started by a bare name, the launcher exits":
      # `sh <name>` and `bash <name>` from the directory holding it give no
      # path to resolve; a tree beside that directory is not used.
      for via in [lvShByName, lvBashByName]:
        checkpoint "via=" & $via
        let run = runAsciidoc(pythonPath = some("/nonexistent"), via = via,
          besideModules = ["share/python-modules/asciidoc/__init__.py", "share/python-modules/asciidoc/asciidoc.py"])
        check run.built
        check run.code == 127
        check run.imported.len == 0
        if run.code != 127 or run.imported.len > 0:
          echo run.output

    test "a root whose path holds a colon is refused":
      let run = runAsciidoc(pythonPath = some("/nonexistent"),
        installCopy = "co:lon/usr")
      check run.built
      check run.code == 127
      check run.imported.len == 0
      if run.code != 127 or run.imported.len > 0:
        echo run.output

    test "the launcher exits when its root holds no package":
      let run = runAsciidoc(pythonPath = some("/nonexistent"),
        rewrite = proc (launcher: string): string =
          doAssert "-d \"$MODULE_ROOT/asciidoc\"" in launcher
          launcher.replace("-d \"$MODULE_ROOT/asciidoc\"", "-d \"$MODULE_ROOT/missing\""))
      check run.built
      check run.code == 127
      check run.imported.len == 0
      if run.code != 127 or run.imported.len > 0:
        echo run.output

    test "an asciidoc package in the working directory is not imported":
      # The launcher's `-P` keeps the working directory off sys.path.
      for via in [lvDirect, lvLinkChain, lvPathLookup]:
        checkpoint "via=" & $via
        let run = runAsciidoc(pythonPath = some("/nonexistent"), via = via,
          modules = ["asciidoc/__init__.py", "asciidoc/asciidoc.py", "sitecustomize.py"])
        check run.built
        check run.code == 0
        check "stub asciidoc --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

    test "the caller's other PYTHONPATH entries still reach Python":
      # The control: the working directory, named outright, stays on the
      # path, so the supplied module is imported, and the tests above can
      # fail.
      let run = runAsciidoc(pythonPath = some("/nonexistent:{work}"))
      check run.built
      check run.code == 0
      check run.imported == @["work:sitecustomize.py"]
