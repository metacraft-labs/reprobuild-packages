## Test support for the Nim developer tools' recipes: the edges a recipe's
## `build:` block registers, read back from the build-action registry.

import std/strutils

import repro_project_dsl

proc compileAction*(buildName: string): BuildActionDef =
  ## The compile-and-stage edge `emitNimToolBuild` registered for
  ## `buildName`.
  for action in registeredBuildActions():
    if action.id == buildName & ".compile":
      return action
  raise newException(ValueError, "no compile action for " & buildName)

proc argv*(action: BuildActionDef): seq[string] =
  ## The argv of an `inlineExecCall` edge.
  for arg in action.call.arguments:
    if arg.name == "argv":
      return arg.encodedValue.split('\x1f')
  raise newException(ValueError, "no argv in " & action.id)

proc toolNames*(deps: openArray[string]): seq[string] =
  ## Declared dependencies without their version constraints.
  for dep in deps:
    result.add(dep.split(' ')[0])

proc usedTools*(): seq[string] =
  ## Every tool some registered edge declares.
  for action in registeredBuildActions():
    for tool in action.toolIdentityRefs:
      if tool notin result:
        result.add(tool)
