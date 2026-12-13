## Test support for recipes that install a Python launcher: build the
## launcher with the recipe's own install actions, then start it the ways a
## user, a profile or a build reaches it, from a working directory holding
## modules the test supplies, and report which of them Python imported.
##
## Each shell action runs under `sh -ec` in a stub source tree the test
## supplies, with `$extracted` and `$out` substituted as the from-source
## providers substitute them. The launcher then runs without PYTHONPATH,
## PYTHONSAFEPATH, PYTHONSTARTUP, PYTHONHOME or PYTHONUSERBASE from the
## test's own environment; `pythonPath`, when given, is the caller's
## PYTHONPATH.

import std/[options, os, strtabs, strutils, tempfiles]

import repro_core/ambient_execution
import repro_project_dsl

type
  LaunchVia* = enum
    ## How the test starts the launcher.
    lvDirect          ## by its path
    lvLinkChain       ## through an absolute link to a relative link in a
                      ## profile-style `bin` directory
    lvPathLookup      ## by name, from a `bin` directory first on PATH that
                      ## holds only a relative link to it
    lvBashLink        ## as `bash <that link>`
    lvPathNoDirname   ## by name, with PATH holding only that `bin`
                      ## directory and one with `python3` and `readlink`
    lvShByName        ## as `sh <name>` from a `bin` directory holding a link
                      ## to it, the working directory
    lvBashByName      ## as `bash <name>` from that directory

  LauncherRun* = object
    built*: bool             ## every build action that ran succeeded
    code*: int               ## the launcher's exit status
    output*: string          ## the failing action's output, or the launcher's
    imported*: seq[string]   ## the supplied modules Python imported

proc markerName(group, module: string): string =
  group & "_" & module.replace('/', '_')

proc writeMarkerModule(path, marker: string) =
  createDir(parentDir(path))
  writeFile(path, "open(" & escape(marker) & ", 'w').close()\n")

proc runLauncher*(packageName, command: string;
                  sourceTree: openArray[(string, string)];
                  modules: openArray[string];
                  args: openArray[string] = [];
                  pythonPath = none(string);
                  rewrite: proc (launcher: string): string = nil;
                  skipAction: proc (command: string): bool = nil;
                  via = lvLinkChain;
                  installCopy = "";
                  buildTreeModules: openArray[string] = [];
                  besideModules: openArray[string] = []): LauncherRun =
  ## Builds `packageName`'s launcher `command` over `sourceTree` (relative
  ## path, content), skipping the actions `skipAction` names, and starts it
  ## as `via` says with `args`. `rewrite`, when given, edits the installed
  ## launcher first.
  ##
  ## `modules` are placed in the working directory (paths relative to it,
  ## such as `sitecustomize.py`). With `installCopy` (a path relative to
  ## the test's root, such as `mirror/usr`), the built tree is copied there
  ## and the copy is the one started; `buildTreeModules` (paths relative to
  ## the built tree) are then replaced in the original. For `lvShByName`
  ## and `lvBashByName`, the working directory is a `bin` directory and
  ## `besideModules` are placed relative to its parent. Each placed module
  ## records its import; `imported` lists them as `work:<path>`,
  ## `build:<path>` and `beside:<path>`. `pythonPath` may use `{work}` for
  ## the working directory.
  let root = createTempDir("repro-launcher-", "")
  defer: removeDir(root)
  let extracted = root / "source"
  let prefix = root / "prefix"
  let markers = root / "imported"
  let profile = root / "profile" / "bin"
  let shortcuts = root / "shortcuts"
  let lone = root / "lone" / "bin"
  let tools = root / "tools"
  let work =
    if via in {lvShByName, lvBashByName}: root / "beside" / "bin"
    else: root / "work"
  for path in [extracted, prefix, work, markers, profile, shortcuts, lone,
               tools]:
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

  if rewrite != nil:
    let built = prefix / "bin" / command
    writeFile(built, rewrite(readFile(built)))
  var tree = prefix
  var placed: seq[(string, string)] = @[]   # (label, marker file)
  if installCopy.len > 0:
    tree = root / installCopy
    createDir(parentDir(tree))
    copyDirWithPermissions(prefix, tree)
    for module in buildTreeModules:
      let marker = markers / markerName("build", module)
      writeMarkerModule(prefix / module, marker)
      placed.add(("build:" & module, marker))
  let installed = tree / "bin" / command
  let fromRoot = relativePath(installed, root)
  createSymlink(".." / ".." / fromRoot, profile / command)
  createSymlink(profile / command, shortcuts / command)
  createSymlink(".." / ".." / fromRoot, lone / command)
  if via in {lvShByName, lvBashByName}:
    createSymlink(installed, work / command)
  for tool in ["python3", "readlink"]:
    let found = uncontrolledFindExe(tool)
    doAssert found.len > 0, tool & " is not on PATH"
    createSymlink(found, tools / tool)
  for module in modules:
    let marker = markers / markerName("work", module)
    writeMarkerModule(work / module, marker)
    placed.add(("work:" & module, marker))
  for module in besideModules:
    let marker = markers / markerName("beside", module)
    writeMarkerModule(parentDir(work) / module, marker)
    placed.add(("beside:" & module, marker))

  let byName = @[shell, "-c", "exec " & command & " \"$@\"", "sh"]
  var argv: seq[string]
  case via
  of lvDirect: argv = @[installed]
  of lvLinkChain: argv = @[shortcuts / command]
  of lvPathLookup, lvPathNoDirname: argv = byName
  of lvBashLink, lvBashByName:
    let bash = uncontrolledFindExe("bash")
    doAssert bash.len > 0, "bash is not on PATH"
    argv = @[bash, if via == lvBashLink: lone / command else: command]
  of lvShByName: argv = @[shell, command]

  var env = newStringTable(modeCaseSensitive)
  for key, value in envPairs():
    if key notin ["PYTHONPATH", "PYTHONSAFEPATH", "PYTHONSTARTUP",
                  "PYTHONHOME", "PYTHONUSERBASE"]:
      env[key] = value
  if pythonPath.isSome:
    env["PYTHONPATH"] = pythonPath.get.replace("{work}", work)
  case via
  of lvPathLookup: env["PATH"] = lone & ":" & env.getOrDefault("PATH")
  of lvPathNoDirname: env["PATH"] = lone & ":" & tools
  else: discard
  let execution = uncontrolledExecArgvEx(argv & @args, env = env,
    workingDir = work)
  result.code = execution.exitCode
  result.output = execution.output
  for (label, marker) in placed:
    if fileExists(marker):
      result.imported.add(label)
