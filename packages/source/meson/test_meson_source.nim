import std/[options, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro

when defined(posix):
  import ../python_launcher_links

const
  ## Enough of Meson's source tree for its install actions.
  MesonStub = {
    "mesonbuild/__init__.py": "",
    "mesonbuild/mesonmain.py": "import sys\n" &
      "print('stub meson', *sys.argv[1:])\n",
  }
  ExpectedUrl =
    "https://github.com/mesonbuild/meson/releases/download/1.6.1/meson-1.6.1.tar.gz"
  ExpectedHash =
    "1eca49eb6c26d58bbee67fd3337d8ef557c0804e30a6d16bfdf269db997464de"

when defined(posix):
  proc runMeson(pythonPath = none(string); via = lvLinkChain;
                rewrite: proc (launcher: string): string = nil;
                modules: openArray[string] = ["sitecustomize.py"];
                installCopy = "";
                buildTreeModules: openArray[string] = [];
                besideModules: openArray[string] = []): LauncherRun =
    runLauncher("mesonSource", "meson", MesonStub, modules, ["--version"],
      pythonPath = pythonPath, rewrite = rewrite, via = via,
      installCopy = installCopy, buildTreeModules = buildTreeModules,
      besideModules = besideModules)

suite "mesonSource recipe":
  test "source metadata is pinned":
    let spec = registeredFetchSpec("mesonSource")
    check spec.packageName == "mesonSource"
    check spec.url == ExpectedUrl
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("mesonSource")
    check versions.len == 1
    check versions[0].version == "1.6.1"
    check versions[0].sourceRevision == "1.6.1"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository ==
      "https://github.com/mesonbuild/meson"

  test "Python and shell helpers are available while building Meson":
    let nativeDeps = registeredNativeBuildDeps("mesonSource")
    for tool in [
      "python3 >=3.11", "sh", "rm", "mkdir", "curl", "mv", "sha256sum",
      "tar", "gzip", "cp", "chmod", "patchelf",
    ]:
      check tool in nativeDeps
    check registeredRuntimeDeps("mesonSource") == @["python3 >=3.11", "readlink"]

  test "the package exports one Meson executable":
    let artifacts = registeredArtifacts("mesonSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "mesonSource"
    check artifacts[0].artifactName == "meson"
    check artifacts[0].kind == dakExecutable

  test "install actions copy the Python package and write a launcher":
    let rows = registeredShellActions("mesonSource")
    check rows.len == 4
    for index, row in rows:
      check row.packageName == "mesonSource"
      check row.artifactName == "meson"
      check row.id == "mesonSource-meson-" & $(index + 1)

    check rows[0].command == "mkdir -p $out/share/meson $out/bin"
    check rows[1].command ==
      "cp -r $extracted/mesonbuild $out/share/meson/"
    # One printf argument per launcher line.
    check rows[2].command == "printf '%s\\n' " &
      MesonLauncherLines.mapIt("'" & it & "'").join(" ") & " > $out/bin/meson"
    check rows[3].command == "chmod +x $out/bin/meson"

  test "the launcher resolves its own path and checks the root":
    let lines = @MesonLauncherLines
    check lines[0] == "#!/bin/sh"
    for line in [
        "case $0 in */*) ;; *) exit 127 ;; esac",
        "MESON_SELF=$(readlink -f -- \"$0\") || exit 127",
        "[ -f \"$MESON_SELF\" ] || exit 127",
        "case $MESON_SELF in */bin/meson) ;; *) exit 127 ;; esac",
        "MESON_ROOT=${MESON_SELF%/bin/meson}/share/meson",
        "case $MESON_ROOT in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
        "[ -d \"$MESON_ROOT/mesonbuild\" ] || exit 127",
        "[ \"$MESON_ROOT/../../bin/meson\" -ef \"$MESON_SELF\" ] || exit 127",
        "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
          "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)",
        "MESON_PYTHONPATH=$MESON_ROOT$CALLER_PYTHONPATH",
        "case $MESON_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac",
        "PYTHONPATH=\"$MESON_PYTHONPATH\" exec python3 -P -m " &
          "mesonbuild.mesonmain \"$@\""]:
      check line in lines
    let text = lines.join("\n")
    check "$out" notin text
    check "dirname" notin text
    check "${PYTHONPATH:+" notin text
    check "'" notin text

  when defined(posix):
    test "through a profile-style link, the launcher runs with its own root":
      for callerPath in [none(string), some("/nonexistent"),
                         some(":/nonexistent"), some("/nonexistent:"),
                         some("::")]:
        checkpoint "PYTHONPATH=" & $callerPath
        let run = runMeson(pythonPath = callerPath)
        check run.built
        check run.code == 0
        check "stub meson --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

    test "started directly, the launcher runs with its own root":
      let run = runMeson(pythonPath = some(":/nonexistent"), via = lvDirect)
      check run.built
      check run.code == 0
      check "stub meson --version" in run.output
      check run.imported.len == 0

    test "started by name from a bin directory holding only a link to it":
      let run = runMeson(pythonPath = some("/nonexistent"),
        via = lvPathLookup)
      check run.built
      check run.code == 0
      check "stub meson --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started as bash <link>":
      let run = runMeson(pythonPath = some("/nonexistent"), via = lvBashLink)
      check run.built
      check run.code == 0
      check "stub meson --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started by name with no dirname on PATH":
      let run = runMeson(pythonPath = some("/nonexistent"),
        via = lvPathNoDirname)
      check run.built
      check run.code == 0
      check "stub meson --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "a stale or mutable build tree next to an installed launcher is not used":
      # The built tree is copied elsewhere, as the install mirror is; the
      # original stays where it was built, with its modules replaced. The
      # copy, started through a profile link, runs its own root.
      let run = runMeson(pythonPath = some("/nonexistent"),
        installCopy = "mirror/usr", buildTreeModules = [
            "share/meson/mesonbuild/__init__.py",
            "share/meson/mesonbuild/mesonmain.py"])
      check run.built
      check run.code == 0
      check "stub meson --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started by a bare name, the launcher exits":
      # `sh meson` and `bash meson` from the directory holding it give no
      # path to resolve; a tree beside that directory is not used.
      for via in [lvShByName, lvBashByName]:
        checkpoint "via=" & $via
        let run = runMeson(pythonPath = some("/nonexistent"), via = via,
          besideModules = [
            "share/meson/mesonbuild/__init__.py",
            "share/meson/mesonbuild/mesonmain.py"])
        check run.built
        check run.code == 127
        check run.imported.len == 0
        if run.code != 127 or run.imported.len > 0:
          echo run.output

    test "a root whose path holds a colon is refused":
      let run = runMeson(pythonPath = some("/nonexistent"),
        installCopy = "co:lon/usr")
      check run.built
      check run.code == 127
      check run.imported.len == 0
      if run.code != 127 or run.imported.len > 0:
        echo run.output

    test "the launcher exits when its root holds no package":
      let run = runMeson(pythonPath = some("/nonexistent"),
        rewrite = proc (launcher: string): string =
          doAssert "}/share/meson" in launcher
          launcher.replace("}/share/meson", "}/share/missing"))
      check run.built
      check run.code == 127
      check run.imported.len == 0
      if run.code != 127 or run.imported.len > 0:
        echo run.output

    test "the caller's other PYTHONPATH entries still reach Python":
      # The control: the working directory, named outright, stays on the
      # path, so the supplied module is imported, and the tests above can
      # fail.
      let run = runMeson(pythonPath = some("/nonexistent:{work}"))
      check run.built
      check run.code == 0
      check run.imported == @["work:sitecustomize.py"]

    test "a mesonbuild package in the working directory is not imported":
      # Meson configures from inside a source tree; the launcher's `-P`
      # keeps that directory off sys.path.
      for via in [lvDirect, lvLinkChain, lvPathLookup]:
        checkpoint "via=" & $via
        let run = runMeson(pythonPath = some("/nonexistent"), via = via,
          modules = ["mesonbuild/__init__.py", "mesonbuild/mesonmain.py",
                     "sitecustomize.py"])
        check run.built
        check run.code == 0
        check "stub meson --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output
