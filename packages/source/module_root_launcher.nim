## Launchers for the catalog's module-root Python recipes: a recipe copies a
## pure-Python package into `share/python-modules` and writes, per console
## script, a POSIX `sh` launcher in `bin`.
##
## A launcher resolves its own path with `readlink -f`, through any symbolic
## links, and uses the `share/python-modules` beside the `bin` directory it is
## installed in, so an installed copy runs its own tree and the output is
## relocatable. It exits with status 127 when it was started by a name
## without a `/`, when it does not resolve to a file named `bin/<command>`,
## when the module root is not an absolute path free of `:`, when the root
## lacks the package, or when the tree's `bin/<command>` is not the launcher
## itself. `PYTHONPATH` is the module root followed by the caller's non-empty
## entries. The launcher runs `python3 -P`, so it requires Python 3.11 or
## newer; an older interpreter rejects `-P` and the launcher exits non-zero.

import std/[sequtils, strutils]

const ModuleRootDir* = "share/python-modules"

proc moduleRootLines(command, packagePath: string): seq[string] =
  ## The lines that set `MODULE_ROOT`, or exit with status 127.
  ## `packagePath` is the package's directory or module file, relative to
  ## the module root.
  let test = if packagePath.endsWith(".py"): "-f" else: "-d"
  @[
    "case $0 in */*) ;; *) exit 127 ;; esac",
    "LAUNCHER_SELF=$(readlink -f -- \"$0\") || exit 127",
    "[ -f \"$LAUNCHER_SELF\" ] || exit 127",
    "case $LAUNCHER_SELF in */bin/" & command & ") ;; *) exit 127 ;; esac",
    "MODULE_ROOT=${LAUNCHER_SELF%/bin/" & command & "}/" & ModuleRootDir,
    "case $MODULE_ROOT in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
    "[ " & test & " \"$MODULE_ROOT/" & packagePath & "\" ] || exit 127",
    "[ \"$MODULE_ROOT/../../bin/" & command & "\" -ef \"$LAUNCHER_SELF\" ] " &
      "|| exit 127",
  ]

proc moduleLauncherLines*(command, packagePath, module, entry: string):
    seq[string] =
  ## The lines of `bin/<command>`: runs `<module>:<entry>` the way a console
  ## script would, with `<command>` as `sys.argv[0]`. None holds a single
  ## quote, as the install action quotes each with them.
  @["#!/bin/sh"] & moduleRootLines(command, packagePath) & @[
    "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
      "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)",
    "LAUNCHER_PYTHONPATH=$MODULE_ROOT$CALLER_PYTHONPATH",
    "case $LAUNCHER_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac",
    "PYTHONPATH=\"$LAUNCHER_PYTHONPATH\" exec python3 -P -c " &
      "\"import sys; sys.path[:] = [p for p in sys.path if p]; " &
      "del sys.argv[0]; from " & module & " import " & entry &
      " as main; sys.exit(main())\" " & command & " \"$@\"",
  ]

proc moduleRootPrinterLines*(command, packagePath: string): seq[string] =
  ## The lines of `bin/<command>` for a recipe's module-root command: prints
  ## the module root, for recipes that assemble an interpreter with it.
  @["#!/bin/sh"] & moduleRootLines(command, packagePath) &
    @["echo \"$MODULE_ROOT\""]

proc writeLauncherAction*(command: string; lines: openArray[string]): string =
  ## The shell action that writes `$out/bin/<command>` from `lines` and marks
  ## it executable.
  "printf '%s\\n' " & lines.mapIt("'" & it & "'").join(" ") &
    " > $out/bin/" & command & " && chmod +x $out/bin/" & command
