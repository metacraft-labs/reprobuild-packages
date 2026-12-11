## Test support for recipes that install a Python launcher: run it the way a
## user would, from a directory holding modules planted to shadow the
## standard library's or the package's own, and report which of them Python
## imported.
##
## `python3 -c`, `-m` and `-` put the directory Python is started from first
## on `sys.path`; `-P` (Python 3.11) leaves it out. The recipe's own build
## actions write the launcher: each shell action runs under `sh -ec` in a
## stub source tree the test supplies, with `$extracted` and `$out`
## substituted as the from-source providers substitute them. The launcher
## then runs with the `python3` on PATH and without PYTHONSAFEPATH in its
## environment, and without PYTHONPATH unless the test passes the one a
## caller might have, so only the launcher decides what is on `sys.path`.

import std/[options, os, strtabs, strutils]

import repro_core/ambient_execution
import repro_project_dsl

type
  PlantedRun* = object
    built*: bool             ## every build action succeeded
    code*: int               ## the launcher's exit status
    output*: string          ## the failing action's output, or the launcher's
    imported*: seq[string]   ## the planted modules Python imported

var plantedRuns = 0

proc pythonHasSafePath*(): bool =
  ## Whether the `python3` on PATH accepts `-P` (3.11 or newer).
  uncontrolledExecArgvEx(["python3", "-P", "-c", "pass"]).exitCode == 0

proc runPlanted*(packageName, command: string;
                 sourceTree: openArray[(string, string)];
                 planted: openArray[string];
                 args: openArray[string] = [];
                 rewrite: proc (launcher: string): string = nil;
                 pythonPath = none(string)): PlantedRun =
  ## Builds `packageName`'s launcher `command` over `sourceTree` (relative
  ## path, content), plants each module of `planted` (a path relative to the
  ## working directory, such as `random.py` or `pkg/__init__.py`) and runs
  ## the launcher with `args`. `rewrite`, when given, edits the installed
  ## launcher first. `pythonPath`, when given, is the caller's PYTHONPATH,
  ## with `{work}` standing for the working directory's absolute path.
  inc plantedRuns
  # No spaces: build actions substitute `$extracted` and `$out` unquoted,
  # as the providers' own paths never need quoting.
  let root = getTempDir() / ("repro-planted-" & packageName & "-" &
    $getCurrentProcessId() & "-" & $plantedRuns)
  removeDir(root)
  createDir(root)
  defer: removeDir(root)
  let extracted = root / "source"
  let prefix = root / "prefix"
  let work = root / "untrusted"
  let markers = root / "imported"
  for path in [extracted, prefix, work, markers]:
    createDir(path)
  for (relative, content) in sourceTree:
    createDir(parentDir(extracted / relative))
    writeFile(extracted / relative, content)

  let shell = uncontrolledFindExe("sh")
  doAssert shell.len > 0, "sh is not on PATH"
  for action in registeredShellActions(packageName):
    let script = dslPortSubstituteShellPlaceholders(
      action.command, "", extracted, prefix)
    let execution = uncontrolledExecArgvEx([shell, "-ec", script],
      workingDir = extracted)
    if execution.exitCode != 0:
      result.code = execution.exitCode
      result.output = action.id & ": " & execution.output
      return
  result.built = true

  let launcher = prefix / "bin" / command
  if rewrite != nil:
    writeFile(launcher, rewrite(readFile(launcher)))
  for module in planted:
    let marker = markers / module.replace('/', '_')
    createDir(parentDir(work / module))
    writeFile(work / module, "open(" & escape(marker) & ", 'w').close()\n")

  var env = newStringTable(modeCaseSensitive)
  for key, value in envPairs():
    if key notin ["PYTHONPATH", "PYTHONSAFEPATH", "PYTHONSTARTUP",
                  "PYTHONHOME", "PYTHONUSERBASE"]:
      env[key] = value
  if pythonPath.isSome:
    env["PYTHONPATH"] = pythonPath.get.replace("{work}", work)
  let execution = uncontrolledExecArgvEx(@[launcher] & @args, env = env,
    workingDir = work)
  result.code = execution.exitCode
  result.output = execution.output
  for module in planted:
    if fileExists(markers / module.replace('/', '_')):
      result.imported.add(module)
