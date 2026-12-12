## Test support for recipes that publish or consume module-root commands:
## runs their registered steps against fixture prefixes, with a `cp` that
## refuses any source outside the fixture, so a step that strays never
## copies from the test host (SEC-755).

import std/[os, strutils]

import repro_core/ambient_execution
import repro_project_dsl

import ./python_module_fixture
import ./python_module_root

proc rootCommandSteps*(packageName, command: string;
                       build: proc () {.nimcall.}): seq[string] =
  ## The registered steps of `packageName` that write `bin/<command>`.
  resetDslPortShellStateForPackage(packageName)
  build()
  for action in registeredShellActions(packageName):
    if "$out/bin/" & command in action.command:
      result.add(action.command)

proc probePublishedRootCommand*(fixture, packageName, command: string;
                                build: proc () {.nimcall.}): ModuleRootProbe =
  ## Runs the recipe's own steps that write `bin/<command>` over an output
  ## that already holds a module tree, then runs the command the ways a
  ## consumer reaches it.
  let outDir = fixture / "output prefix"
  let extracted = fixture / "sdist source"
  writeTree(outDir, {"share/python-modules/fixture_module.py": ""})
  createDir(outDir / "bin")
  let steps = rootCommandSteps(packageName, command, build)
  doAssert steps.len > 0, "no step writes bin/" & command
  let run = runShellSteps(steps, extracted, outDir)
  doAssert run.code == 0, run.output
  probeModuleRootCommand(fixture, outDir, command)

proc rootCommandFaults*(probe: ModuleRootProbe): seq[string] =
  ## How the probed command departs from printing its own tree, or nothing
  ## with a failure status when it has no tree beside it.
  for (label, run) in [("direct", probe.direct),
                       ("absolute symlink", probe.viaSymlink),
                       ("relative symlink chain", probe.viaRelativeSymlink)]:
    if run.code != 0 or run.output != probe.expected:
      result.add(label & ": status " & $run.code & ", printed " &
        run.output.escape)
  if probe.copied.code == 0 or probe.copied.output != "":
    result.add("copy without a tree: status " & $probe.copied.code &
      ", printed " & probe.copied.output.escape)
  if probe.linkedToSlash.code == 0 or probe.linkedToSlash.output != "":
    result.add("tree linked to /: status " & $probe.linkedToSlash.code &
      ", printed " & probe.linkedToSlash.output.escape)

type
  StubRoot* = enum
    ## What a fixture dependency's module-root command does.
    srOwnTree       ## the catalog's command: prints its own tree
    srEmpty         ## prints an empty line and succeeds
    srSlash         ## prints `/`
    srOtherTree     ## prints a directory outside its own prefix
    srFails         ## prints nothing and fails
    srRelative      ## prints its own tree as a path relative to the
                    ## directory it is run from
    srTreeLinkedToSlash ## the catalog's command, with its
                        ## `share/python-modules` a symbolic link to `/`

  RootFixture* = object
    pathBin*: string        ## symlinks to every dependency's command
    guardBin*: string       ## the refusing `cp`
    refused*: string        ## created when that `cp` refuses a source
    prefixes*: seq[string]  ## each dependency's installed prefix

proc stubScript(dep: string; root: StubRoot; other, tree: string): string =
  case root
  of srOwnTree: pythonModuleRootScript(dep).join("\n") & "\n"
  of srEmpty: "#!/bin/sh\necho\n"
  of srSlash: "#!/bin/sh\necho /\n"
  of srOtherTree: "#!/bin/sh\nprintf '%s\\n' " & quoteShell(other) & "\n"
  of srFails: "#!/bin/sh\nexit 1\n"
  of srRelative:
    # Up from the physical working directory to `/`, then down to the tree.
    "#!/bin/sh\ntree=" & quoteShell(tree) & "\nrel=\nhere=$(pwd -P)\n" &
      "while [ \"$here\" != / ]; do rel=../$rel; here=${here%/*}; " &
      "[ -n \"$here\" ] || here=/; done\n" &
      "printf '%s\\n' \"$rel${tree#/}\"\n"
  of srTreeLinkedToSlash: pythonModuleRootScript(dep).join("\n") & "\n"

proc rootFixture*(fixture: string;
                  deps: openArray[(string, seq[(string, string)])];
                  stub: proc (dep: string): StubRoot = nil): RootFixture =
  ## Installs each `(command, files of its module tree)` in its own prefix
  ## under `fixture/deps`, its command on PATH through a symbolic link, as a
  ## profile or path mode provides it. `stub` replaces what a command does.
  ## A scratch directory outside every prefix is `fixture/elsewhere`.
  result.pathBin = fixture / "path bin"
  createDir(result.pathBin)
  let elsewhere = fixture / "elsewhere"
  writeTree(elsewhere, {"stray.py": "# not a dependency's tree\n"})
  for (dep, files) in deps:
    let prefix = fixture / "deps" / dep
    let kind = if stub == nil: srOwnTree else: stub(dep)
    if kind == srTreeLinkedToSlash:
      createDir(prefix / "share")
      createSymlink("/", prefix / PythonModulesDir)
    else:
      createDir(prefix / PythonModulesDir)
      writeTree(prefix / PythonModulesDir, files)
    writeExecutable(prefix / "bin" / dep, stubScript(dep, kind, elsewhere,
      expandFilename(prefix) / PythonModulesDir))
    createSymlink(prefix / "bin" / dep, result.pathBin / dep)
    result.prefixes.add(prefix)
  # The fixture's `cp` refuses every absolute source outside the fixture, `/`
  # included, so a regression fails the test instead of copying host files.
  result.refused = fixture / "cp-outside-fixture-refused"
  let realCp = uncontrolledFindExe("cp", followSymlinks = false)
  doAssert realCp.len > 0
  result.guardBin = fixture / "guard bin"
  writeExecutable(result.guardBin / "cp", "#!/bin/sh\n" &
    "for arg in \"$@\"; do case $arg in -*) ;; " &
    quoteShell(fixture) & "|" & quoteShell(fixture) & "/*) ;; " &
    "/*) : > " & quoteShell(result.refused) & "; " &
    "printf 'refused: cp of %s\\n' \"$arg\" >&2; exit 99;; esac; done\n" &
    "exec " & quoteShell(realCp) & " \"$@\"\n")

proc pathPrefix*(roots: RootFixture): seq[string] =
  @[roots.guardBin, roots.pathBin]
