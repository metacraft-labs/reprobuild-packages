## Tests for the standard launcher of a Python entry script
## (python_entry_launcher.nim). The demo packages
## (tests/fixtures/python-entry-launcher) install a stub with the shape of
## an upstream entry script such as ddgr's or tremc's: one file, the
## standard library only, started by `#!/usr/bin/env python3`. Each run
## starts the installed command from a directory of planted modules
## (python_launcher_checks.nim), with the caller's PYTHONPATH as given.

import std/[options, strutils, unittest]

import repro_project_dsl

import ./python_entry_launcher
# The packages live in a module of their own: declared in a test's main
# module, a package makes the provider-mode build a provider.
import "../../tests/fixtures/python-entry-launcher/entry_launcher_demos"

when defined(posix):
  import ./python_launcher_checks

const
  EntryStub = {
    "demo":
      "#!/usr/bin/env python3\n" &
      "import os, random, sys, tempfile\n" &
      "try:\n" &
      "    import entry_extra\n" &
      "except ImportError:\n" &
      "    pass\n" &
      "print('stub entry', *sys.argv[1:])\n" &
      "print('PYTHONSAFEPATH=' + os.environ.get('PYTHONSAFEPATH', ''))\n",
  }
  ## Shadows of the two standard-library modules the stub imports, in the
  ## working directory and in a directory below it.
  Shadows = ["random.py", "tempfile.py", "lib/random.py", "lib/tempfile.py"]

suite "the standard Python entry launcher":
  test "installs the script under libexec and the launcher in bin":
    let rows = registeredShellActions("entryLauncherDemoSource")
    check rows.len == 1
    check "cp $extracted/demo $out/libexec/demo" in rows[0].command
    check "chmod 644 $out/libexec/demo" in rows[0].command
    check "> $out/bin/demo && chmod 755 $out/bin/demo" in rows[0].command
    check pythonEntryScriptPath("demo") == "libexec/demo"

  test "the launcher filters PYTHONPATH and runs python3 -P":
    let launcher = pythonEntryLauncher("demo")
    check launcher.startsWith("#!/bin/sh\n")
    check AbsolutePythonPath in launcher
    check launcher.endsWith("exec python3 -P \"$prefix/libexec/demo\" \"$@\"\n")
    check "PYTHONSAFEPATH=1\nexport PYTHONSAFEPATH\n" in launcher
    let hooked = pythonEntryLauncher("demo", hooks = true)
    check "PYTHONSAFEPATH" notin hooked
    check AbsolutePythonPath in hooked
    check " -P " in hooked
    check pythonEntryLauncher("tool", interpreter = "python3-with-modules").endsWith(
      "exec python3-with-modules -P \"$prefix/libexec/tool\" \"$@\"\n")
    check "PYTHONPATH=\"$prefix/share/demo:${PYTHONPATH#:}\"" in
      pythonEntryLauncher("demo", modules = ["share/demo"])

  when defined(posix):
    test "a wrapped entry script ignores relative PYTHONPATH entries":
      check pythonHasSafePath()
      for pythonPath in ["lib", "lib:.", ".:lib", "./lib", ":lib", "lib:",
                         "lib::", "lib/../lib", "."]:
        let run = runPlanted("entryLauncherDemoSource", "demo", EntryStub,
          Shadows, ["--help"], pythonPath = some(pythonPath))
        check run.built
        check run.code == 0
        check "stub entry --help" in run.output
        check run.imported.len == 0
        check run.entryScripts.len == 0
        if run.code != 0 or run.imported.len > 0:
          echo pythonPath, ": ", run.output, " ", run.imported

    test "the script installed as upstream installs it imports the planted modules":
      # The control: the same script started by its own `#!` line takes the
      # relative entry, so the test above can fail.
      let run = runPlanted("entryAsUpstreamDemoSource", "demo", EntryStub,
        Shadows, ["--help"], pythonPath = some("lib:."))
      check run.built
      check run.code == 0
      check run.imported == @["lib/random.py", "lib/tempfile.py"]
      check run.entryScripts == @["bin/demo"]

    test "without the PYTHONPATH filter the launcher imports the planted modules":
      let run = runPlanted("entryLauncherDemoSource", "demo", EntryStub,
        Shadows, ["--help"], pythonPath = some("lib:."),
        rewrite = proc (launcher: string): string =
          launcher.replace(AbsolutePythonPath & "\n", ""))
      check run.built
      check run.imported == @["lib/random.py", "lib/tempfile.py"]

    test "absolute PYTHONPATH entries still reach the script":
      let run = runPlanted("entryLauncherDemoSource", "demo", EntryStub,
        ["abs/entry_extra.py", "random.py"], ["--help"],
        pythonPath = some("lib::{work}/abs:."))
      check run.code == 0
      check run.imported == @["abs/entry_extra.py"]

    test "the package's module directory comes first, without an empty entry":
      # With no absolute caller entry left, PYTHONPATH is the module
      # directory alone; a `:` after it would stand for the working
      # directory.
      for pythonPath in [none(string), some(""), some("lib:.")]:
        let run = runPlanted("entryModulesDemoSource", "demo", EntryStub,
          Shadows, ["--help"], pythonPath = pythonPath,
          plantedInPrefix = ["share/demo/entry_extra.py"])
        check run.code == 0
        check run.imported == @["$out/share/demo/entry_extra.py"]

    test "the script's own directory stays off sys.path":
      # Modules beside the script, as in a shared /usr/libexec. Both -P and
      # PYTHONSAFEPATH keep that directory off; the hooks launcher has -P
      # alone.
      let planted = ["libexec/random.py", "libexec/tempfile.py"]
      for package in ["entryLauncherDemoSource", "entryHooksDemoSource"]:
        let run = runPlanted(package, "demo", EntryStub,
          [], ["--help"], plantedInPrefix = planted)
        check run.code == 0
        check run.imported.len == 0
      # The control: without -P, Python puts libexec/ first.
      let control = runPlanted("entryHooksDemoSource", "demo", EntryStub,
        [], ["--help"], plantedInPrefix = planted,
        rewrite = proc (launcher: string): string =
          launcher.replace(" -P ", " "))
      check control.imported == @["$out/libexec/random.py", "$out/libexec/tempfile.py"]

    test "the Python programs the command starts get PYTHONSAFEPATH=1":
      let run = runPlanted("entryLauncherDemoSource", "demo", EntryStub,
        [], ["--help"])
      check run.code == 0
      check "PYTHONSAFEPATH=1\n" in run.output

    test "a tool that runs hooks leaves PYTHONSAFEPATH unset":
      # A hook is the user's own Python program, which may import modules
      # from its own directory; the variable would take that off sys.path.
      let run = runPlanted("entryHooksDemoSource", "demo", EntryStub,
        Shadows, ["--help"], pythonPath = some("lib:."))
      check run.code == 0
      check "PYTHONSAFEPATH=\n" in run.output
      check run.imported.len == 0
      check run.entryScripts.len == 0
