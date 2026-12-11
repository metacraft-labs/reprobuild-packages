## The catalog's standard launcher for a Python entry script: a command
## upstream ships as a script that starts with `#!/usr/bin/env python3`
## (or `python`), such as ddgr's or tremc's.
##
## Started through that line, the script runs with whatever the caller's
## environment holds. An empty `PYTHONPATH` entry (a leading, trailing or
## doubled `:`) stands for the directory the command is started from, and a
## relative one for a directory below it; both come ahead of the standard
## library on `sys.path`, so a `random.py` left in a checkout, a download
## folder or `/tmp` is imported in place of the standard library's. Python
## also puts the script's own directory first, which is wherever the script
## was installed.
##
## So a recipe installs such a script with `installPythonEntry`: the script
## goes to `libexec/<command>`, not executable, and `bin/<command>` becomes
## an `sh` launcher that
##
## - keeps only the absolute entries of the caller's `PYTHONPATH`, after the
##   package's own module directories if it has any;
## - runs the interpreter with `-P`, so neither the working directory nor
##   the script's directory comes first on `sys.path`;
## - sets `PYTHONSAFEPATH=1`, so the Python programs the command starts
##   keep the same rule. A tool that runs hooks (`hooks = true`) does not
##   set it: a hook is the user's own Python program, which may import
##   modules from its own directory, and the variable would take that
##   directory off its `sys.path`.
##
## `-P` and `PYTHONSAFEPATH` arrived in Python 3.11, so a recipe that uses
## this launcher requires `python3 >=3.11` at run time. `scripts/
## check_catalog.py` (`repro lint`) rejects a Python entry script that a
## recipe installs any other way.

import std/os

const
  PythonEntryLauncherMarker* =
    "# The catalog's standard launcher for a Python entry script."
    ## The launcher's second line, which says what the file is to someone
    ## who finds it in a `bin/`.
  AbsolutePythonPath* =
    "PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; do " &
    "case $e in /*) printf ':%s' \"$e\";; esac; done)"
    ## Keeps the absolute entries of the caller's `PYTHONPATH`, each after a
    ## `:`. An empty or relative entry names the working directory or a
    ## directory below it.

proc pythonEntryScriptPath*(command: string): string =
  ## Where `installPythonEntry` puts the script of `command`, relative to
  ## the installation prefix: one level down, as `bin/` is, so a script
  ## that finds its data from its own path (`<dir>/../share`) still does.
  "libexec/" & command

proc pythonEntryLauncher*(command: string; hooks = false;
                          modules: openArray[string] = [];
                          interpreter = "python3"): string =
  ## The text of `bin/<command>`, the standard launcher of the script at
  ## `pythonEntryScriptPath(command)`. `modules` are directories relative
  ## to the prefix that go first on `PYTHONPATH`, for a script that
  ## imports modules installed beside it.
  var own = ""
  for module in modules:
    own.add("$prefix/" & module & ":")
  result =
    "#!/bin/sh\n" &
    PythonEntryLauncherMarker & "\n" &
    "prefix=$(CDPATH= cd -- \"$(dirname -- \"$0\")/..\" && pwd)\n" &
    AbsolutePythonPath & "\n" &
    "PYTHONPATH=\"" & own & "${PYTHONPATH#:}\"\n" &
    "PYTHONPATH=${PYTHONPATH%:}\n" &
    "if [ -n \"$PYTHONPATH\" ]; then export PYTHONPATH; else unset PYTHONPATH; fi\n"
  if not hooks:
    result.add("PYTHONSAFEPATH=1\nexport PYTHONSAFEPATH\n")
  result.add("exec " & interpreter & " -P \"$prefix/" &
    pythonEntryScriptPath(command) & "\" \"$@\"\n")

proc installPythonEntry*(script, command: string; hooks = false;
                         modules: openArray[string] = [];
                         interpreter = "python3"): string =
  ## One shell action that installs the upstream entry script `script`
  ## (such as `$extracted/ddgr`) as `command`: the script to
  ## `$out/libexec/<command>`, mode 644, and its standard launcher to
  ## `$out/bin/<command>`, mode 755. The action runs `mkdir`, `cp` and
  ## `chmod`.
  let target = "$out/" & pythonEntryScriptPath(command)
  "mkdir -p $out/bin $out/libexec" &
    " && cp " & script & " " & target &
    " && chmod 644 " & target &
    " && printf '%s' " &
    quoteShell(pythonEntryLauncher(command, hooks, modules, interpreter)) &
    " > $out/bin/" & command &
    " && chmod 755 $out/bin/" & command
