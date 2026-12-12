## Build steps shared by the catalog's module-root Python recipes.
##
## A module-root recipe copies a pure-Python package into
## `share/python-modules` and publishes a command, named after the recipe,
## that prints that directory. A consumer runs the command and copies the
## directory into its own tree.
##
## The command prints an existing directory or nothing: it resolves its own
## path through symlinks (a profile or a path-mode PATH entry usually reaches
## it through one), and exits non-zero with nothing on stdout unless
## `share/python-modules` beside its `bin` directory is, as a physical path,
## that directory of its own prefix. A hard-linked or copied command has no
## such directory beside it, and a `share/python-modules` that is a symbolic
## link elsewhere (to `/`, say) does not resolve to it. It uses only shell built-ins and
## `readlink`, so a consumer that runs it declares `readlink` and nothing
## else.

import std/[os, strutils]

const PythonModulesDir* = "share/python-modules"

proc pythonModuleRootScript*(command: string): seq[string] =
  ## The lines of `bin/<command>`.
  @[
    "#!/bin/sh",
    "# Prints the directory that holds the " & command & " Python modules.",
    "self=$0",
    "hops=0",
    "while [ -L \"$self\" ]; do",
    "  hops=$((hops + 1))",
    "  [ \"$hops\" -le 40 ] || { printf '%s\\n' \"" & command &
      ": too many symbolic links: $0\" >&2; exit 1; }",
    "  link=$(readlink -- \"$self\") || exit 1",
    "  case $link in",
    "    /*) self=$link ;;",
    "    *) if [ \"${self#*/}\" != \"$self\" ]; then self=${self%/*}/$link; " &
      "else self=$link; fi ;;",
    "  esac",
    "done",
    "case $self in */*) bindir=${self%/*} ;; *) bindir=. ;; esac",
    "prefix=$(CDPATH= cd -P -- \"$bindir/..\" 2>/dev/null && pwd -P) && " &
      "root=$(CDPATH= cd -P -- \"$bindir/../" & PythonModulesDir &
      "\" 2>/dev/null && pwd -P) && " &
      "[ \"$root\" = \"${prefix%/}/" & PythonModulesDir & "\" ] || {",
    "  printf '%s\\n' \"" & command & ": no " & PythonModulesDir &
      " beside $0\" >&2",
    "  exit 1",
    "}",
    "printf '%s\\n' \"$root\"",
  ]

proc pythonModuleResetCommand*(paths: openArray[string]): string =
  ## Removes earlier outputs of the step, so a rebuild after a version bump
  ## or a dropped dependency leaves nothing stale behind. A tree copied from a
  ## read-only module root may itself be read-only, so write permission is
  ## restored before the removal.
  var quoted: seq[string] = @[]
  for path in paths:
    quoted.add("\"$out/" & path & "\"")
  "for stale in " & quoted.join(" ") & "; do " &
    "if [ -d \"$stale\" ] && [ ! -L \"$stale\" ]; then " &
    "chmod -R u+w \"$stale\"; fi; " &
    "rm -rf \"$stale\"; done"

proc pythonModuleTreeCommands*(command: string; sources: openArray[string];
                               distInfo: string): seq[string] =
  ## Clears the previous output, then copies `sources` (paths relative to the
  ## extracted sdist) into `share/python-modules`, with the sdist's
  ## `PKG-INFO` as the distribution's `METADATA`.
  result.add(pythonModuleResetCommand([PythonModulesDir, "bin/" & command]))
  result.add("mkdir -p \"$out/bin\" \"$out/" & PythonModulesDir & "/" &
    distInfo & "\"")
  for source in sources:
    doAssert source.len > 0 and not source.isAbsolute and
      ".." notin source.split('/'), "not a path inside the sdist: " & source
    result.add("cp -a \"$extracted\"/" & quoteShellPosix(source) &
      " \"$out/" & PythonModulesDir & "/\"")
  result.add("cp \"$extracted/PKG-INFO\" \"$out/" & PythonModulesDir & "/" &
    distInfo & "/METADATA\"")

proc pythonModuleRootCommands*(command: string): seq[string] =
  ## Writes and marks executable `bin/<command>`.
  var quoted: seq[string] = @[]
  for line in pythonModuleRootScript(command):
    quoted.add(quoteShellPosix(line))
  @[
    "printf '%s\\n' " & quoted.join(" ") & " > \"$out/bin/" & command & "\"",
    "chmod +x \"$out/bin/" & command & "\"",
  ]

const PythonModuleRootTools* = ["sh", "mkdir", "rm", "cp", "chmod"]
  ## The tools `pythonModuleTreeCommands` and `pythonModuleRootCommands` run.
