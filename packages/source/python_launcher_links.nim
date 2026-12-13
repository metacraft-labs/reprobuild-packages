## Test support for recipes that install a Python launcher: build the
## launcher with the recipe's own install actions, then run it the way a
## profile or a path-mode PATH entry reaches it, through symbolic links in
## other directories, from a working directory holding modules the test
## supplies, and report which of them Python imported.
##
## Each shell action runs under `sh -ec` in a stub source tree the test
## supplies, with `$extracted` and `$out` substituted as the from-source
## providers substitute them. The launcher then runs without PYTHONPATH,
## PYTHONSAFEPATH, PYTHONSTARTUP, PYTHONHOME or PYTHONUSERBASE from the test's
## own environment; `pythonPath`, when given, is the caller's PYTHONPATH.

import std/[options, os, strtabs, strutils]

import repro_core/ambient_execution
import repro_project_dsl

type
  LauncherRun* = object
    built*: bool             ## every build action that ran succeeded
    code*: int               ## the launcher's exit status
    output*: string          ## the failing action's output, or the launcher's
    imported*: seq[string]   ## the supplied modules Python imported

var launcherRuns = 0

proc runLauncher*(packageName, command: string;
                  sourceTree: openArray[(string, string)];
                  modules: openArray[string];
                  args: openArray[string] = [];
                  pythonPath = none(string);
                  rewrite: proc (launcher: string): string = nil;
                  skipAction: proc (command: string): bool = nil;
                  throughLinks = true): LauncherRun =
  ## Builds `packageName`'s launcher `command` over `sourceTree` (relative
  ## path, content), skipping the actions `skipAction` names; places each
  ## module of `modules` (a path relative to the working directory, such as
  ## `random.py` or `sitecustomize.py`) in the working directory; and runs
  ## the launcher with `args`. `rewrite`, when given, edits the installed
  ## launcher first. With `throughLinks`, the launcher is started through a
  ## chain of two links: an absolute link in one directory to a relative
  ## link in a profile-style `bin` directory, which names the installed
  ## launcher. `pythonPath` may use `{work}` for the working directory.
  inc launcherRuns
  # No spaces: build actions substitute `$extracted` and `$out` unquoted.
  let root = getTempDir() / ("repro-launcher-" & packageName & "-" &
    $getCurrentProcessId() & "-" & $launcherRuns)
  removeDir(root)
  createDir(root)
  defer: removeDir(root)
  let extracted = root / "source"
  let prefix = root / "prefix"
  let work = root / "work"
  let markers = root / "imported"
  let profile = root / "profile" / "bin"
  let shortcuts = root / "shortcuts"
  for path in [extracted, prefix, work, markers, profile, shortcuts]:
    createDir(path)
  for (relative, content) in sourceTree:
    createDir(parentDir(extracted / relative))
    writeFile(extracted / relative, content)

  let shell = uncontrolledFindExe("sh")
  doAssert shell.len > 0, "sh is not on PATH"
  for action in registeredShellActions(packageName):
    if skipAction != nil and skipAction(action.command):
      continue
    let script = dslPortSubstituteShellPlaceholders(
      action.command, "", extracted, prefix)
    let execution = uncontrolledExecArgvEx([shell, "-ec", script],
      workingDir = extracted)
    if execution.exitCode != 0:
      result.code = execution.exitCode
      result.output = action.id & ": " & execution.output
      return
  result.built = true

  let installed = prefix / "bin" / command
  if rewrite != nil:
    writeFile(installed, rewrite(readFile(installed)))
  var started = installed
  if throughLinks:
    createSymlink(".." / ".." / "prefix" / "bin" / command, profile / command)
    createSymlink(profile / command, shortcuts / command)
    started = shortcuts / command
  for module in modules:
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
  let execution = uncontrolledExecArgvEx(@[started] & @args, env = env,
    workingDir = work)
  result.code = execution.exitCode
  result.output = execution.output
  for module in modules:
    if fileExists(markers / module.replace('/', '_')):
      result.imported.add(module)

proc withRootLine*(launcher, variable, value: string): string =
  ## `launcher` with its first `<variable>=` line set to `<variable>=<value>`.
  var lines = launcher.split('\n')
  for index, line in lines:
    if line.startsWith(variable & "="):
      lines[index] = variable & "=" & value
      return lines.join("\n")
  doAssert false, "no " & variable & "= line in the launcher"
