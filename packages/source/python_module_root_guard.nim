## The one form in which a recipe copies from a module root that a
## dependency's command printed (SEC-755).
##
## A module-root command (`python_module_root.nim`) prints the
## `share/python-modules` directory of its own installed prefix. A consumer
## copies from it only through `pythonModuleRootCopy`, which emits the check
## and the copy together: the dependency's command is resolved, through
## symbolic links, to `<prefix>/bin`; the directory it prints must be an
## absolute path that is, as a physical path, exactly
## `<prefix>/share/python-modules`; and the copy reads from that physical
## path. Otherwise the step stops with a diagnostic before anything is
## copied.
##
## The emission runs `command -v`, `readlink -f`, `cd -P`, `pwd -P`, `mkdir`
## and `cp`, so a consumer declares `readlink`, `mkdir` and `cp`.
## `scripts/module_root_copies.py` expands each call whose arguments are
## string literals to the text below (its `module_root_copy` is the same
## template, held to this one by a golden test) and accepts that text and
## no other copy from a command's output.

import std/strutils

import ./python_module_root

const
  CommandNameChars = {'a' .. 'z', '0' .. '9', '.', '_', '+', '-'}
  PathChars = {'A' .. 'Z', 'a' .. 'z', '0' .. '9', '.', '_', '+', '-', '/'}

proc isCommandName(value: string): bool =
  value.len > 0 and value[0] in {'a' .. 'z', '0' .. '9'} and
    value.allCharsInSet(CommandNameChars)

proc isPlainRelativePath(value: string): bool =
  ## `.`, or a relative path with no empty, `.` or `..` component.
  if value == ".":
    return true
  if value.len == 0 or not value.allCharsInSet(PathChars):
    return false
  for part in value.split('/'):
    if part.len == 0 or part == "." or part == "..":
      return false
  true

proc isDestination(value: string): bool =
  ## `$out`, or a shell variable, optionally followed by a plain relative
  ## path: `$out/lib/x`, `$MODULE_ROOT`.
  if value.len < 2 or value[0] != '$':
    return false
  let slash = value.find('/')
  let name = if slash < 0: value[1 .. ^1] else: value[1 ..< slash]
  if name.len == 0 or name[0] notin {'A' .. 'Z', 'a' .. 'z', '_'} or
      not name.allCharsInSet({'A' .. 'Z', 'a' .. 'z', '0' .. '9', '_'}):
    return false
  # The engine substitutes `$out`, `$extracted` and `$fetch` as text, so a
  # longer name that starts with one of them would not survive.
  if name notin ["out", "extracted"] and (name.startsWith("out") or
      name.startsWith("extracted") or name.startsWith("fetch")):
    return false
  slash < 0 or isPlainRelativePath(value[slash + 1 .. ^1])

proc pythonModuleRootCopy*(dep, sub, dest, consumer: string): string =
  ## The shell that copies `<root>/<sub>` (`.` for the root's contents)
  ## into the directory `dest`, where `<root>` is the module root the
  ## catalog command `dep` prints, once it is checked; or exits 1. The
  ## whole emission is one brace group, so a step may place it anywhere a
  ## command goes.
  doAssert isCommandName(dep), "not a command name: " & dep
  doAssert isPlainRelativePath(sub), "not a plain relative path: " & sub
  doAssert isDestination(dest), "not a destination: " & dest
  doAssert isCommandName(consumer), "not a command name: " & consumer
  "{ module_cmd=$(command -v " & dep & ") && " &
    "module_real=$(readlink -f -- \"$module_cmd\") && " &
    "module_prefix=${module_real%/*/*} && " &
    "module_root=$(" & dep & ") && " &
    "case $module_root in /*) ;; *) false ;; esac && " &
    "module_physical=$(CDPATH= cd -P -- \"$module_root\" && pwd -P) && " &
    "[ \"$module_physical\" = \"$module_prefix/" & PythonModulesDir &
    "\" ] || { printf '%s\\n' \"" & consumer & ": " & dep &
    " printed no module root\" >&2; exit 1; }; " &
    "mkdir -p \"" & dest & "\" && " &
    "cp -a \"$module_physical/" & sub & "\" \"" & dest & "/\" || exit 1; }"

const PythonModuleRootCopyTools* = ["readlink", "mkdir", "cp"]
  ## The tools `pythonModuleRootCopy` runs beyond the shell's built-ins.
