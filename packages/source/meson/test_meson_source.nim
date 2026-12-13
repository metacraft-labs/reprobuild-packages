import std/[options, strutils, unittest]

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
    check registeredRuntimeDeps("mesonSource") == @["python3 >=3.11"]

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
    check rows[2].command.startsWith("printf '%s\\n' '#!/bin/sh' ")
    check rows[2].command.contains("'MESON_ROOT=$out/share/meson'")
    check rows[2].command.contains(
      "'[ -n \"$MESON_ROOT\" ] && [ -d \"$MESON_ROOT/mesonbuild\" ] || exit 127'")
    check rows[2].command.contains("'CALLER_PYTHONPATH=$(IFS=:; set -f; " &
      "for e in ${PYTHONPATH-}; do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)'")
    check rows[2].command.contains(
      "'case $MESON_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac'")
    check rows[2].command.contains("'PYTHONPATH=\"$MESON_PYTHONPATH\" " &
      "exec python3 -P -m mesonbuild.mesonmain \"$@\"'")
    check not rows[2].command.contains("${PYTHONPATH:+")
    check not rows[2].command.contains("dirname")
    check rows[2].command.endsWith("> $out/bin/meson")
    check rows[3].command == "chmod +x $out/bin/meson"

  when defined(posix):
    test "through a profile-style link, the launcher runs with its own root":
      # A profile or a path-mode PATH entry reaches the launcher through
      # links in other directories. Empty entries in the caller's
      # PYTHONPATH stand for the working directory and are dropped.
      for callerPath in [none(string), some("/nonexistent"),
                         some(":/nonexistent"), some("/nonexistent:"),
                         some("::")]:
        checkpoint "PYTHONPATH=" & $callerPath
        let run = runLauncher("mesonSource", "meson", MesonStub,
          ["sitecustomize.py"], ["--version"], pythonPath = callerPath)
        check run.built
        check run.code == 0
        check "stub meson --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

    test "started directly, the launcher runs with its own root":
      let run = runLauncher("mesonSource", "meson", MesonStub,
        ["sitecustomize.py"], ["--version"],
        pythonPath = some(":/nonexistent"), via = lvDirect)
      check run.built
      check run.code == 0
      check "stub meson --version" in run.output
      check run.imported.len == 0

    test "when the installed root is gone, the root beside its bin is used":
      let run = runLauncher("mesonSource", "meson", MesonStub,
        ["sitecustomize.py"], ["--version"],
        pythonPath = some("/nonexistent"),
        rewrite = proc (launcher: string): string =
          launcher.withRootLine("MESON_ROOT", "/nonexistent/share/meson"))
      check run.built
      check run.code == 0
      check "stub meson --version" in run.output
      check run.imported.len == 0

    test "the launcher exits when no root holds mesonbuild":
      for root in ["", "/nonexistent/share/meson"]:
        checkpoint "MESON_ROOT=" & root
        let run = runLauncher("mesonSource", "meson", MesonStub,
          ["sitecustomize.py"], ["--version"],
          pythonPath = some("/nonexistent"),
          rewrite = proc (launcher: string): string =
            launcher.withRootLine("MESON_ROOT", root).replace(
              "}/share/meson ;;", "}/share/missing ;;"))
        check run.built
        check run.code == 127
        check run.imported.len == 0
        if run.code != 127 or run.imported.len > 0:
          echo run.output

    test "the caller's other PYTHONPATH entries still reach Python":
      # The control: the working directory, named outright, stays on the
      # path, so the supplied module is imported, and the tests above can
      # fail.
      let run = runLauncher("mesonSource", "meson", MesonStub,
        ["sitecustomize.py"], ["--version"],
        pythonPath = some("/nonexistent:{work}"))
      check run.built
      check run.code == 0
      check run.imported == @["sitecustomize.py"]

    test "started by name from a bin directory holding only a link to it":
      let run = runLauncher("mesonSource", "meson", MesonStub,
        ["sitecustomize.py"], ["--version"],
        pythonPath = some("/nonexistent"), via = lvPathLookup)
      check run.built
      check run.code == 0
      check "stub meson --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started as bash <link>":
      let run = runLauncher("mesonSource", "meson", MesonStub,
        ["sitecustomize.py"], ["--version"],
        pythonPath = some("/nonexistent"), via = lvBashLink)
      check run.built
      check run.code == 0
      check "stub meson --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "started by name with no dirname on PATH":
      let run = runLauncher("mesonSource", "meson", MesonStub,
        ["sitecustomize.py"], ["--version"],
        pythonPath = some("/nonexistent"), via = lvPathNoDirname)
      check run.built
      check run.code == 0
      check "stub meson --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "a mesonbuild package in the working directory is not imported":
      # Meson configures from inside a source tree; the launcher's
      # `-P` keeps that directory off sys.path.
      for via in [lvDirect, lvLinkChain, lvPathLookup]:
        checkpoint "via=" & $via
        let run = runLauncher("mesonSource", "meson", MesonStub,
          ["mesonbuild/__init__.py", "mesonbuild/mesonmain.py",
           "sitecustomize.py"], ["--version"],
          pythonPath = some("/nonexistent"), via = via)
        check run.built
        check run.code == 0
        check "stub meson --version" in run.output
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output
