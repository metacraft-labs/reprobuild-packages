import std/[strutils, unittest]

import repro_project_dsl
import ./repro

when defined(posix):
  import ../python_launcher_checks

const
  ## Enough of gyp-next's source tree for its install action, with an
  ## entry point that imports two standard-library modules a launcher's
  ## working directory could shadow.
  GypStub = {
    "pylib/gyp/__init__.py":
      "def script_main():\n" &
      "    import random, sys, tempfile\n" &
      "    print('stub gyp', *sys.argv[1:])\n" &
      "    return 0\n",
    "pylib/packaging/__init__.py": "",
  }

suite "gypSource recipe":
  test "the launcher keeps the working directory off sys.path":
    let rows = registeredShellActions("gypSource")
    check rows.len == 1
    check "exec python3 -P -c \"import gyp; gyp.script_main()\" \"$@\"" in
      rows[0].command
    check rows[0].command.contains("> $out/bin/gyp")

  test "Python 3.11, the first with -P, is required to build and to run":
    check "python3 >=3.11" in registeredNativeBuildDeps("gypSource")
    check registeredRuntimeDeps("gypSource") == @["python3 >=3.11"]

  when defined(posix):
    test "the launcher imports nothing planted where it is started":
      check pythonHasSafePath()
      let run = runPlanted("gypSource", "gyp", GypStub,
        ["random.py", "tempfile.py", "gyp.py"], ["--help"])
      check run.built
      check run.code == 0
      check "stub gyp --help" in run.output
      check run.imported.len == 0
      if run.code != 0 or run.imported.len > 0:
        echo run.output

    test "without -P the same launcher imports the planted modules":
      # The control: proves the plants are found once the working
      # directory is on sys.path, so the test above can fail.
      let run = runPlanted("gypSource", "gyp", GypStub,
        ["random.py", "tempfile.py"], ["--help"],
        rewrite = proc (launcher: string): string =
          launcher.replace(" -P ", " "))
      check run.built
      check run.imported == @["random.py", "tempfile.py"]
