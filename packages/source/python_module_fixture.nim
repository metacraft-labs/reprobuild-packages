## Test support for the module-root Python recipes: runs a recipe's
## registered shell steps the way the engine's from-source-custom provider
## does (`sh -c 'set -e; ...; cd "$extracted"; STEP'`, with `$extracted` and
## `$out` substituted), against fixture trees in a scratch directory.

import std/[algorithm, os, osproc, strtabs, strutils]

import repro_core/ambient_execution
import repro_project_dsl

type
  StepRun* = object
    code*: int
    output*: string

var fixtureSerial = 0

proc newFixtureDir*(label: string): string =
  ## A fresh directory whose name has a space in it, so unquoted `$out` or
  ## `$extracted` placeholders break the run.
  inc fixtureSerial
  result = getTempDir() / ("repro " & label & "-" & $getCurrentProcessId() &
    "-" & $fixtureSerial)
  doAssert not dirExists(result)
  createDir(result)

proc makeTreeWritable*(root: string) =
  if not dirExists(root):
    return
  setFilePermissions(root, getFilePermissions(root) + {fpUserWrite, fpUserExec})
  for path in walkDirRec(root, yieldFilter = {pcDir, pcFile},
                         followFilter = {pcDir}):
    if symlinkExists(path):
      continue
    setFilePermissions(path, getFilePermissions(path) + {fpUserWrite})

proc makeTreeReadOnly*(root: string) =
  for path in walkDirRec(root, yieldFilter = {pcDir, pcFile},
                         followFilter = {pcDir}):
    if not symlinkExists(path):
      setFilePermissions(path, getFilePermissions(path) -
        {fpUserWrite, fpGroupWrite, fpOthersWrite})
  setFilePermissions(root, getFilePermissions(root) -
    {fpUserWrite, fpGroupWrite, fpOthersWrite})

proc removeFixtureDir*(root: string) =
  makeTreeWritable(root)
  removeDir(root)

proc writeTree*(root: string; files: openArray[(string, string)]) =
  for (relative, content) in files:
    createDir(parentDir(root / relative))
    writeFile(root / relative, content)

proc writeExecutable*(path, content: string) =
  createDir(parentDir(path))
  writeFile(path, content)
  setFilePermissions(path, {fpUserRead, fpUserWrite, fpUserExec,
    fpGroupRead, fpGroupExec, fpOthersRead, fpOthersExec})

proc fixtureEnv*(pathPrefix: openArray[string]): StringTableRef =
  result = newStringTable(modeCaseSensitive)
  for key, value in envPairs():
    result[key] = value
  var path: seq[string] = @[]
  for entry in pathPrefix:
    path.add(entry)
  path.add(getEnv("PATH"))
  result["PATH"] = path.join($PathSep)

proc shellPath*(): string =
  result = uncontrolledFindExe("sh")
  doAssert result.len > 0, "no sh on PATH"

proc runShellSteps*(commands: openArray[string]; extracted, outDir: string;
                    pathPrefix: openArray[string] = []): StepRun =
  ## Runs `commands` in order, stopping at the first that fails.
  let env = fixtureEnv(pathPrefix)
  for command in commands:
    let substituted = dslPortSubstituteShellPlaceholders(
      command, "", extracted, outDir)
    let script = "set -e; mkdir -p " & quoteShell(extracted) &
      "; mkdir -p " & quoteShell(outDir) & "; cd " & quoteShell(extracted) &
      "; " & substituted
    let execution = uncontrolledExecArgvEx([shellPath(), "-c", script],
      env = env)
    result.code = execution.exitCode
    result.output.add(execution.output)
    if result.code != 0:
      return

proc runProgram*(argv: openArray[string]; pathPrefix: openArray[string] = [];
                 workingDir = ""; mergeStderr = true): StepRun =
  let options =
    if mergeStderr: {poStdErrToStdOut}
    else: {}
  let execution = uncontrolledExecArgvEx(argv, options = options,
    env = fixtureEnv(pathPrefix), workingDir = workingDir)
  StepRun(code: execution.exitCode, output: execution.output)

proc listTree*(root: string): seq[string] =
  ## Every file, directory and symlink under `root`, relative and sorted.
  for path in walkDirRec(root, yieldFilter = {pcFile, pcDir, pcLinkToFile,
                                              pcLinkToDir},
                         followFilter = {pcDir}, relative = true):
    result.add(path.replace('\\', '/'))
  result.sort()

type
  ModuleRootProbe* = object
    direct*: StepRun          ## `bin/<command>` run by its own path
    viaSymlink*: StepRun      ## run through an absolute symlink elsewhere
    viaRelativeSymlink*: StepRun ## run through a chain with a relative link
    copied*: StepRun          ## a copy with no tree beside it (stdout only)
    linkedToSlash*: StepRun   ## a copy whose `share/python-modules` is a
                              ## symbolic link to `/` (stdout only)
    expected*: string         ## the module root, resolved, plus a newline

proc probeModuleRootCommand*(fixture, outDir, command: string):
    ModuleRootProbe =
  ## Runs the module-root command the ways a consumer may reach it.
  let script = outDir / "bin" / command
  result.expected = expandFilename(outDir / "share/python-modules") & "\n"
  result.direct = runProgram([script])
  let linkBin = fixture / "profile bin"
  createDir(linkBin)
  createSymlink(script, linkBin / command)
  result.viaSymlink = runProgram([linkBin / command])
  let chainBin = fixture / "chain" / "bin"
  createDir(chainBin)
  createSymlink(".." / ".." / "profile bin" / command, chainBin / "hop")
  createSymlink("hop", chainBin / command)
  result.viaRelativeSymlink = runProgram([chainBin / command])
  let copyBin = fixture / "copied" / "bin"
  createDir(copyBin)
  copyFileWithPermissions(script, copyBin / command)
  result.copied = runProgram([copyBin / command], mergeStderr = false)
  let linked = fixture / "linked"
  createDir(linked / "bin")
  createDir(linked / "share")
  copyFileWithPermissions(script, linked / "bin" / command)
  createSymlink("/", linked / "share/python-modules")
  result.linkedToSlash = runProgram([linked / "bin" / command],
    mergeStderr = false)

type
  ModuleRecipeRun* = object
    steps*: StepRun
    modules*: seq[string]     ## listing of `share/python-modules`
    bin*: seq[string]         ## listing of `bin`
    outDir*: string           ## the build output
    groupOrOthersWritable*: seq[string] ## module files others may write
    probe*: ModuleRootProbe

proc runModuleRecipe*(fixture, packageName: string; build: proc () {.nimcall.};
                      sdistFiles: openArray[(string, string)];
                      staleOutput: openArray[(string, string)] = [];
                      worldWritable = false): ModuleRecipeRun =
  ## Builds a module-root recipe against a fixture sdist, over an output that
  ## already holds `staleOutput` (an earlier build's files), and probes the
  ## published command.
  let extracted = fixture / "sdist source"
  let outDir = fixture / "output prefix"
  writeTree(extracted, sdistFiles)
  if worldWritable:
    # As an extraction by root of an sdist that records 0666/0777 leaves it.
    for path in walkDirRec(extracted, yieldFilter = {pcFile, pcDir}):
      setFilePermissions(path, getFilePermissions(path) +
        {fpGroupWrite, fpOthersWrite})
  writeTree(outDir, staleOutput)
  resetDslPortShellStateForPackage(packageName)
  build()
  var commands: seq[string] = @[]
  for action in registeredShellActions(packageName):
    commands.add(action.command)
  result.outDir = outDir
  result.steps = runShellSteps(commands, extracted, outDir)
  if result.steps.code != 0:
    return
  result.modules = listTree(outDir / "share/python-modules")
  result.bin = listTree(outDir / "bin")
  for path in result.modules:
    let full = outDir / "share/python-modules" / path
    if not symlinkExists(full) and getFilePermissions(full) *
        {fpGroupWrite, fpOthersWrite} != {}:
      result.groupOrOthersWritable.add(path)
  result.probe = probeModuleRootCommand(fixture, outDir,
    registeredArtifacts(packageName)[0].artifactName)
