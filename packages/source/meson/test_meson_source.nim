import std/[options, strutils, unittest]

import repro_project_dsl
import ./repro

when defined(posix):
  import ../python_launcher_checks

const
  ## The launcher line that keeps the caller's PYTHONPATH entries, as the
  ## install action writes it (printf's `%` doubled), less the empty ones.
  CallerPythonPathFilter = "CALLER_PYTHONPATH=$(IFS=:; set -f; " &
    "for e in ${PYTHONPATH-}; do [ -z \"$e\" ] || printf \":%%s\" \"$e\"; done)"
  ## Enough of Meson's source tree for its install actions: ``meson.py``
  ## puts its own directory first on sys.path, as upstream's does, and the
  ## main module imports two standard-library modules a launcher's working
  ## directory could shadow, then prints the ``sys.argv[0]`` Meson records
  ## as the command its re-runs start.
  MesonStub = {
    "meson.py": "import sys\n" &
      "from pathlib import Path\n" &
      "meson_exe = Path(sys.argv[0]).resolve()\n" &
      "if (meson_exe.parent / 'mesonbuild').is_dir():\n" &
      "    sys.path.insert(0, str(meson_exe.parent))\n" &
      "from mesonbuild import mesonmain\n" &
      "if __name__ == '__main__':\n" &
      "    sys.exit(mesonmain.main())\n",
    "mesonbuild/__init__.py": "",
    "mesonbuild/mesonmain.py": "import random, sys, tempfile\n" &
      "def main():\n" &
      "    print('stub meson', sys.argv[0], *sys.argv[1:])\n" &
      "    return 0\n" &
      "if __name__ == '__main__':\n" &
      "    sys.exit(main())\n",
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
      "python3 >=3.8", "sh", "rm", "mkdir", "curl", "mv", "sha256sum",
      "tar", "gzip", "cp", "chmod", "patchelf",
    ]:
      check tool in nativeDeps
    # Run by path, the launcher needs no -P, so no Python 3.11 either.
    check registeredRuntimeDeps("mesonSource") == @["python3 >=3.8"]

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
      "cp -r $extracted/mesonbuild $extracted/meson.py $out/share/meson/"
    # The shell action passes the launcher body as printf's format string.
    # Double the percent there so the installed script receives `${0%/*}`.
    check rows[2].command.contains("MESON_BIN_DIR=${0%%/*}")
    check not rows[2].command.contains("dirname")
    check rows[2].command.contains("PYTHONPATH=")
    # meson.py by path, not `-m`: neither the launcher nor the re-runs Meson
    # records puts the working directory on sys.path, so -P adds nothing.
    check rows[2].command.contains(
      "exec python3 \"$MESON_ROOT/meson.py\" \"$@\"")
    check not rows[2].command.contains("-m mesonbuild")
    check not rows[2].command.contains(" -P ")
    # The caller's PYTHONPATH follows Meson's root without its empty
    # entries, each of which stands for the working directory.
    check rows[2].command.contains(CallerPythonPathFilter)
    check rows[2].command.contains(
      "PYTHONPATH=\"$MESON_ROOT$CALLER_PYTHONPATH\" exec python3 ")
    check not rows[2].command.contains("${PYTHONPATH:+")
    check rows[2].command.endsWith("> $out/bin/meson")
    check rows[3].command == "chmod +x $out/bin/meson"

  when defined(posix):
    test "the launcher imports nothing planted where it is started":
      let run = runPlanted("mesonSource", "meson", MesonStub,
        ["random.py", "tempfile.py", "mesonbuild/__init__.py",
         "mesonbuild/mesonmain.py"], ["--version"])
      check run.built
      check run.code == 0
      # Meson records this path, the script's, for its re-runs.
      check "/share/meson/meson.py --version" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "the re-runs Meson records import nothing planted either":
      # `python3 <prefix>/share/meson/meson.py`, as build.ninja and sudo
      # start it: without -P and without the launcher's PYTHONPATH.
      let run = runPlanted("mesonSource", "meson", MesonStub,
        ["random.py", "tempfile.py", "mesonbuild/__init__.py",
         "mesonbuild/mesonmain.py"], ["--internal", "regenerate"],
        rewrite = proc (launcher: string): string =
          let root = launcher.find("\nMESON_ROOT=")
          doAssert root > 0
          let cut = launcher.find('\n', root + 1) + 1
          launcher[0 ..< cut] & "exec python3 \"$MESON_ROOT/meson.py\" \"$@\"\n")
      check run.built
      check run.code == 0
      check "/share/meson/meson.py --internal regenerate" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "an empty entry in the caller's PYTHONPATH imports nothing planted":
      # A leading, trailing or doubled `:` stands for the working directory,
      # ahead of the standard library. The launcher passes the caller's
      # entries on after Meson's own and drops the empty ones.
      for callerPath in [":", "::", ":/nonexistent", "/nonexistent:",
                         "/nonexistent::/nonexistent"]:
        checkpoint "PYTHONPATH=" & callerPath
        let run = runPlanted("mesonSource", "meson", MesonStub,
          ["random.py", "tempfile.py"], ["--version"],
          pythonPath = some(callerPath))
        check run.built
        check run.code == 0
        check run.imported.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo run.output

    test "the caller's other PYTHONPATH entries still reach Python":
      # The control: the working directory, named outright, stays on the
      # path, so its plants are imported, and the test above can fail.
      let run = runPlanted("mesonSource", "meson", MesonStub,
        ["random.py", "tempfile.py"], ["--version"],
        pythonPath = some("/nonexistent::{work}"))
      check run.built
      check run.code == 0
      check run.imported == @["random.py", "tempfile.py"]

    test "started with -m instead, the same launcher imports the planted modules":
      # The control, the launcher as it was: proves the plants are found
      # once the working directory is on sys.path, so the tests above can
      # fail.
      let run = runPlanted("mesonSource", "meson", MesonStub,
        ["random.py", "tempfile.py"], ["--version"],
        rewrite = proc (launcher: string): string =
          launcher.replace("\"$MESON_ROOT/meson.py\"",
            "-m mesonbuild.mesonmain"))
      check run.built
      check run.imported == @["random.py", "tempfile.py"]
