## xonsh, the Python-powered shell, from its PyPI sdist.
##
## xonsh is pure Python and needs only the standard library; prompt_toolkit
## (with wcwidth) drives its interactive prompt, and without it xonsh falls
## back to a readline prompt. The recipe installs the sdist's three top-level
## packages under `share/xonsh` (`xonsh`, which vendors PLY, and the
## `xontrib` and `xompletions` namespace packages), copies the module roots
## of the catalog's python-prompt-toolkit and python-wcwidth beside them, and
## writes the four commands upstream's `[project.scripts]` declares.
##
## ## Parser tables
##
## xonsh parses with PLY tables that upstream's `setup.py` regenerates on
## every build, because the grammar module differs between CPython minor
## versions; the wheels are tagged `py311` to `py314` for that reason, and the
## sdist carries the tables of CPython 3.11 and 3.12. Like `setup.py`'s
## `build_tables`, the build deletes them and regenerates both with the
## catalog's python3. The hash seed is fixed because the completion grammar
## is assembled from sets, and PLY's `parser.out` debug report is removed, as
## the wheels leave it out. `setup.py` itself is not run: its version step
## calls `git describe`, which inside a checkout of this repository would
## rewrite the version.
##
## The finished tree, prompt_toolkit and wcwidth included, is byte-compiled
## with hash-checked `.pyc` files under the same fixed hash seed, as pip
## installs it for Nixpkgs and Spack: a read-only install cannot write them
## at start-up, and compiling the parser table alone takes about a third of
## a second. The paths are recorded relative to the tree; Python replaces
## them with the real ones when it loads the files.
##
## ## Commands
##
## Each command runs `python3 -P` and prepends the module tree to `sys.path`
## from its own command line instead of exporting `PYTHONPATH`: a shell hands
## its environment to everything it starts, and an exported `PYTHONPATH`
## would put this private prompt_toolkit in front of every Python program run
## from the shell. `sys.argv[0]` is the command's path, as under the console
## script pip writes; xonsh reports it as the running shell. `-P` keeps the
## working directory off the module path. A `PYTHONPATH` the user sets is
## still honored, after the module tree, for xontribs installed elsewhere.
##
## Nixpkgs (`pkgs/by-name/xo/xonsh`, at 0.25.0) builds the wheel with
## setuptools against prompt-toolkit and pygments and wraps it in a Python
## environment whose site directory is added at start-up rather than
## exported; its `extraPackages` argument adds modules to that environment.
## Spack (`py-xonsh`, at 0.23.4) builds with setuptools alone and has no
## variants. Pygments, which only adds syntax highlighting, has no recipe in
## this catalog, so this shell does not highlight.
##
## Digest: the SHA-256 PyPI publishes for `xonsh-0.25.0.tar.gz`, checked
## against the bytes downloaded on 2026-12-10. Built in the cloud sandbox (V2).

import repro_project_dsl

const
  XonshVersion* = "0.25.0"
  XonshSourceUrl* =
    "https://files.pythonhosted.org/packages/35/e3/b0632485c281227e04f6d0fd215df09cf37d7eee247928f1dd7e14a4dc4b/xonsh-0.25.0.tar.gz"
  XonshSourceHash* =
    "87949263855c7b5338092c57b573ee8b959f001352a5631f98cef413995d5c7b"
  XonshSourceRepository* = "https://github.com/xonsh/xonsh"
  XonshModuleRoot* = "share/xonsh"
  XonshPackages* = ["xonsh", "xontrib", "xompletions"]
  XonshParserTables* = ["parser_table", "completion_parser_table"]
  XonshBundledModules* = ["python-prompt-toolkit", "python-wcwidth"]
  XonshNativeBuildDeps* = [
    "python3 >=3.11",
    "python-prompt-toolkit",
    "python-wcwidth",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  XonshRuntimeDeps* = [
    "python3 >=3.11",
  ]
  XonshCommands* = [
    ("xonsh", "xonsh.main"),
    ("xonsh-cat", "xonsh.xoreutils.cat"),
    ("xonsh-uname", "xonsh.xoreutils.uname"),
    ("xonsh-uptime", "xonsh.xoreutils.uptime"),
  ]
  XonshTree = "$out/" & XonshModuleRoot
  XonshByteCompile* =
    "cd " & XonshTree & " && PYTHONHASHSEED=0 python3 -P -m compileall -q " &
      "--invalidation-mode checked-hash xonsh xontrib xompletions " &
      "prompt_toolkit wcwidth"
  # `setup.py`'s `build_tables`, run against the installed tree.
  XonshBuildTables* =
    "import os, sys; root = sys.argv[1]; sys.path.insert(0, root); " &
    "from xonsh.parser import Parser; " &
    "from xonsh.parsers.completion_context import CompletionContextParser; " &
    "out = os.path.join(root, \"xonsh\"); " &
    "Parser(yacc_table=\"parser_table\", outputdir=out, yacc_debug=True); " &
    "CompletionContextParser(yacc_table=\"completion_parser_table\", " &
    "outputdir=out, debug=True)"

proc xonshLauncher*(command, module: string): string =
  ## The shell step writing the launcher of one console script.
  "printf '%s\\n' '#!/bin/sh' " &
    "'MODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../" &
    XonshModuleRoot & "\" && pwd) || exit 1' " &
    "'exec python3 -P -c \"import sys; sys.path.insert(0, sys.argv[1]); " &
    "del sys.argv[:2]; from " & module & " import main; sys.exit(main())\" " &
    "\"$MODULE_ROOT\" \"$0\" \"$@\"' > $out/bin/" & command

proc xonshTablePaths(): string =
  for table in XonshParserTables:
    result.add " " & XonshTree & "/xonsh/" & table & ".py"

package xonshSource:
  versions:
    "0.25.0":
      sourceRevision = XonshVersion
      sourceUrl = XonshSourceUrl
      sourceRepository = XonshSourceRepository

  fetch:
    url: XonshSourceUrl
    sha256: XonshSourceHash
    extractStrip: 1

  nativeBuildDeps:
    # Regenerates the parser tables and byte-compiles the tree.
    "python3 >=3.11"
    # Catalog modules whose commands print their module roots.
    "python-prompt-toolkit"
    "python-wcwidth"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable xonsh:
    build:
      shell "mkdir -p $out/bin " & XonshTree
      var copy = "cp -a"
      for package in XonshPackages:
        copy.add " $extracted/" & package
      shell copy & " " & XonshTree & "/"
      shell "rm -f" & xonshTablePaths()
      shell "PYTHONHASHSEED=0 PYTHONDONTWRITEBYTECODE=1 python3 -P -c '" &
        XonshBuildTables & "' " & XonshTree
      shell "rm -f " & XonshTree & "/xonsh/parser.out"
      var tablesBuilt = ""
      for table in XonshParserTables:
        if tablesBuilt.len > 0:
          tablesBuilt.add " && "
        tablesBuilt.add "test -s " & XonshTree & "/xonsh/" & table & ".py"
      shell tablesBuilt
      shell "for dep in python-prompt-toolkit python-wcwidth; do " &
        "root=$($dep); cp -a \"$root\"/. " & XonshTree & "/; done"
      shell "test -f " & XonshTree & "/prompt_toolkit/__init__.py && " &
        "test -f " & XonshTree & "/wcwidth/__init__.py"
      shell XonshByteCompile
      for (command, module) in XonshCommands:
        shell xonshLauncher(command, module)
        shell "chmod +x $out/bin/" & command

  runtimeDeps:
    "python3 >=3.11"
