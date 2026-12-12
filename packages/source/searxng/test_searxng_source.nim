## The `searxng` recipe: upstream's tree at the commit infra's nixpkgs
## resolves for high-mem-server (measured, see the recipe header), assembled
## with the three requirements no distribution ships.

import std/[options, os, sequtils, strutils, unittest]

import repro_project_dsl
import ../python_module_fixture
import ../python_module_root_test_fixture
import ./repro

when defined(posix):
  import ../python_launcher_links

const
  ## Enough of the tree for the launcher: `searx.webapp` prints its
  ## arguments.
  SearxngStub = {
    "searx/__init__.py": "",
    "searx/webapp.py": "import sys\n" &
      "print('stub searxng', *sys.argv[1:])\n",
  }

proc launcherAction(): string =
  for row in registeredShellActions("searxngSource"):
    if row.command.endsWith("> \"$out/bin/searxng\""):
      return row.command

when defined(posix):
  proc skipHostSteps(command: string): bool =
    ## The steps that need the three catalog modules or an armv7l msgspec.
    "module_physical" in command or command.startsWith("test -f ")

  proc testInterpreter(launcher: string): string =
    ## The test host's `python3` in place of the add-on host's
    ## `/usr/bin/python3`.
    launcher.replace("exec /usr/bin/python3 ", "exec python3 ")

  proc runSearxng(pythonPath = none(string); via = lvLinkChain;
                  rewrite: proc (launcher: string): string = nil;
                  modules: openArray[string] = ["sitecustomize.py"];
                  installCopy = "";
                  buildTreeModules: openArray[string] = [];
                  besideModules: openArray[string] = []): LauncherRun =
    runLauncher("searxngSource", "searxng", SearxngStub,
      modules, ["--version"], pythonPath = pythonPath,
      skipAction = skipHostSteps, via = via,
      rewrite = proc (launcher: string): string =
        let edited = if rewrite == nil: launcher else: rewrite(launcher)
        testInterpreter(edited),
      installCopy = installCopy, buildTreeModules = buildTreeModules,
      besideModules = besideModules)

suite "searxng source recipe":
  test "pins the commit infra resolves for high-mem-server":
    let spec = registeredFetchSpec("searxngSource")
    check spec.url == "https://github.com/searxng/searxng/archive/dce3bb69bb45519bde01c610e09e45cd42fd896c.tar.gz"
    check spec.hashHex ==
      "bdf08984b48d9e6fd7e3eecf8a272aad7bd4ba911cee34e39b677c0ea1595154"
    check spec.extractStrip == 1

  test "assembles exactly the requirements Debian trixie lacks":
    # Everything else SearXNG imports comes from the consuming host's
    # `package(apt, ...)` closure; a dependency appearing here that Debian
    # ships would be a second copy shadowing the distribution's.
    let deps = registeredNativeBuildDeps("searxngSource")
    check @SearxngModuleDeps ==
      @["python-msgspec", "python-httpx-socks", "python-valkey"]
    check "readlink" in deps
    check "python-msgspec" in deps
    check "python-httpx-socks" in deps
    check "python-valkey" in deps
    for dep in deps:
      check not dep.startsWith("python-") or dep in
        ["python-msgspec", "python-httpx-socks", "python-valkey"]
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")

  test "publishes the launcher":
    let artifacts = registeredArtifacts("searxngSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "searxng"
    check artifacts[0].kind == dakExecutable

  test "the launcher resolves its own path and checks the prefix":
    let lines = @SearxngLauncherLines
    check lines[0] == "#!/bin/sh"
    for line in [
        "case $0 in */*) ;; *) exit 127 ;; esac",
        "SEARXNG_SELF=$(readlink -f -- \"$0\") || exit 127",
        "[ -f \"$SEARXNG_SELF\" ] || exit 127",
        "case $SEARXNG_SELF in */bin/searxng) ;; *) exit 127 ;; esac",
        "PREFIX=${SEARXNG_SELF%/bin/searxng}",
        "case $PREFIX in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
        "[ -d \"$PREFIX/lib/python3.13/site-packages/searx\" ] || exit 127",
        "[ \"$PREFIX/bin/searxng\" -ef \"$SEARXNG_SELF\" ] || exit 127",
        "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
          "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)",
        "SEARXNG_PYTHONPATH=$PREFIX/lib/python3.13/site-packages" &
          "$CALLER_PYTHONPATH",
        "case $SEARXNG_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac",
        "PYTHONPATH=\"$SEARXNG_PYTHONPATH\" exec /usr/bin/python3 -P -m " &
          "searx.webapp \"$@\""]:
      check line in lines
    let text = lines.join("\n")
    check "$out" notin text
    check "dirname" notin text
    check "${PYTHONPATH:+" notin text
    check "'" notin text
    check launcherAction() == "printf '%s\\n' " &
      SearxngLauncherLines.mapIt("'" & it & "'").join(" ") &
      " > \"$out/bin/searxng\""
    check registeredRuntimeDeps("searxngSource") == @["readlink"]

  when defined(posix):
    test "through a profile-style link, the launcher runs with its own root":
      for callerPath in [none(string), some("/nonexistent"),
                         some(":/nonexistent"), some("/nonexistent:"),
                         some("::")]:
        checkpoint "PYTHONPATH=" & $callerPath
        let run = runSearxng(pythonPath = callerPath)
        check run.built
        check run.code == 0
        check "stub searxng --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

    test "started directly, the launcher runs with its own root":
      let run = runSearxng(pythonPath = some(":/nonexistent"), via = lvDirect)
      check run.built
      check run.code == 0
      check "stub searxng --version" in run.output
      check run.imported.len == 0

    test "started by name from a bin directory holding only a link to it":
      let run = runSearxng(pythonPath = some("/nonexistent"),
        via = lvPathLookup)
      check run.built
      check run.code == 0
      check "stub searxng --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started as bash <link>":
      let run = runSearxng(pythonPath = some("/nonexistent"), via = lvBashLink)
      check run.built
      check run.code == 0
      check "stub searxng --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started by name with no dirname on PATH":
      let run = runSearxng(pythonPath = some("/nonexistent"),
        via = lvPathNoDirname)
      check run.built
      check run.code == 0
      check "stub searxng --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "a stale or mutable build tree next to an installed launcher is not used":
      # The built tree is copied elsewhere, as the install mirror is; the
      # original stays where it was built, with its modules replaced. The
      # copy, started through a profile link, runs its own root.
      let run = runSearxng(pythonPath = some("/nonexistent"),
        installCopy = "mirror/prefix", buildTreeModules = [
            "lib/python3.13/site-packages/searx/__init__.py",
            "lib/python3.13/site-packages/searx/webapp.py"])
      check run.built
      check run.code == 0
      check "stub searxng --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started by a bare name, the launcher exits":
      # `sh searxng` and `bash searxng` from the directory holding it give no
      # path to resolve; a tree beside that directory is not used.
      for via in [lvShByName, lvBashByName]:
        checkpoint "via=" & $via
        let run = runSearxng(pythonPath = some("/nonexistent"), via = via,
          besideModules = [
            "lib/python3.13/site-packages/searx/__init__.py",
            "lib/python3.13/site-packages/searx/webapp.py"])
        check run.built
        check run.code == 127
        check run.imported.len == 0
        if run.code != 127 or run.imported.len > 0:
          echo run.output

    test "a root whose path holds a colon is refused":
      let run = runSearxng(pythonPath = some("/nonexistent"),
        installCopy = "co:lon/prefix")
      check run.built
      check run.code == 127
      check run.imported.len == 0
      if run.code != 127 or run.imported.len > 0:
        echo run.output

    test "the launcher exits when its root holds no package":
      let run = runSearxng(pythonPath = some("/nonexistent"),
        rewrite = proc (launcher: string): string =
          doAssert "/site-packages/searx\" ] || exit 127" in launcher
          launcher.replace("/site-packages/searx\" ] || exit 127",
            "/site-packages/missing\" ] || exit 127"))
      check run.built
      check run.code == 127
      check run.imported.len == 0
      if run.code != 127 or run.imported.len > 0:
        echo run.output

    test "the caller's other PYTHONPATH entries still reach Python":
      # The control: the working directory, named outright, stays on the
      # path, so the supplied module is imported, and the tests above can
      # fail.
      let run = runSearxng(pythonPath = some("/nonexistent:{work}"))
      check run.built
      check run.code == 0
      check run.imported == @["work:sitecustomize.py"]


    test "a searx package in the working directory is not imported":
      # The launcher's `-P` keeps the working directory off sys.path.
      for via in [lvDirect, lvLinkChain, lvPathLookup]:
        checkpoint "via=" & $via
        let run = runSearxng(pythonPath = some("/nonexistent"), via = via,
          modules = ["searx/__init__.py", "searx/webapp.py",
                     "sitecustomize.py"])
        check run.built
        check run.code == 0
        check "stub searxng --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

when defined(linux):
  suite "searxng module roots":
    const SitePackages = "lib/python3.13/site-packages"

    proc assemble(fixture: string;
                  stub: proc (dep: string): StubRoot = nil):
        (StepRun, RootFixture, string, string) =
      ## Runs the recipe's own steps that create the prefix and copy the
      ## dependencies' module roots into it, against fixture dependencies.
      let outDir = fixture / "output prefix"
      let roots = rootFixture(fixture, [
        ("python-msgspec", @[("msgspec/__init__.py", "# msgspec\n")]),
        ("python-httpx-socks", @[("httpx_socks/__init__.py", "# socks\n")]),
        ("python-valkey", @[("valkey/__init__.py", "# valkey\n")])], stub)
      resetDslPortShellStateForPackage("searxngSource")
      buildSearxngSourcePackage()
      let commands = registeredShellActions("searxngSource").mapIt(it.command)
      let steps = @[commands[0]] &
        commands.filterIt("module_physical" in it)
      doAssert steps.len == 2 and steps[0].startsWith("mkdir -p ")
      let run = runShellSteps(steps, fixture / "searxng source", outDir,
        roots.pathPrefix)
      (run, roots, outDir / SitePackages, outDir)

    test "copies each dependency's own tree":
      let fixture = newFixtureDir("searxng-roots")
      defer: removeFixtureDir(fixture)
      let (run, roots, tree, _) = assemble(fixture)
      check run.code == 0
      check listTree(tree) == @["httpx_socks", "httpx_socks/__init__.py",
        "msgspec", "msgspec/__init__.py", "valkey", "valkey/__init__.py"]
      check not fileExists(roots.refused)

    test "a root that is empty, /, elsewhere or missing stops the build":
      for kind in [srEmpty, srSlash, srOtherTree, srFails, srRelative,
                   srTreeLinkedToSlash]:
        let fixture = newFixtureDir("searxng-bad-root")
        defer: removeFixtureDir(fixture)
        let bad = kind
        let (run, roots, tree, _) = assemble(fixture,
          proc (dep: string): StubRoot =
            if dep == "python-httpx-socks": bad else: srOwnTree)
        checkpoint $bad
        check run.code != 0
        check "searxng: python-httpx-socks printed no module root" in
          run.output
        # Nothing was copied from outside the fixture, from the stray
        # directory, or past the failing dependency.
        check not fileExists(roots.refused)
        check listTree(tree) == @["msgspec", "msgspec/__init__.py"]
