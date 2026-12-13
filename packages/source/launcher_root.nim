## Shell lines for an installed script that finds its own package tree.
##
## A launcher or wrapper installed in `<root>/<bin>` often needs `<root>`:
## to put the package's modules on a search path, to run the real program
## beside it, or to name a sysroot. `launcherRootLines` resolves the
## script's own path with `readlink -f` (a profile or a path-mode PATH entry
## usually reaches it through a symbolic link), takes `relative` from its
## directory, and accepts the result only when it is a non-empty physical
## path other than `/`, with no `:` in it (search paths split at `:`), that
## holds `marker`, a file or directory the package installs there. A script
## started by a bare name (`sh tool`), whose `$0` holds no `/`, has no path
## of its own to resolve and is refused as well. Otherwise the script prints
## a diagnostic and exits with `status` before it uses the root (SEC-763).
##
## The lines run `readlink` and shell built-ins, so a package whose script
## uses them declares `readlink` at run time.

import std/[os, strutils]

proc launcherRootLines*(command, rootVar, relative, marker: string;
                        status = 127): seq[string] =
  ## Sets `$<rootVar>` or exits `status`.
  let root = "\"$" & rootVar & "\""
  @[
    "[ \"${0#*/}\" != \"$0\" ] && " &
      "launcher_self=$(readlink -f -- \"$0\") && [ -n \"$launcher_self\" ] && " &
      rootVar & "=$(CDPATH= cd -P -- \"${launcher_self%/*}/" & relative &
      "\" 2>/dev/null && pwd -P) && [ -n " & root & " ] && " &
      "[ " & root & " != / ] && [ \"${" & rootVar & "#*:}\" = " & root &
      " ] && [ -e \"$" & rootVar & "/" & marker &
      "\" ] || { printf '%s\\n' \"" & command &
      ": no installed tree beside $0\" >&2; exit " & $status & "; }",
  ]

proc searchPathLines*(name, ownPart: string): seq[string] =
  ## Exports `name` as `ownPart` followed by the caller's non-empty entries
  ## of it: an empty entry (a leading, trailing or doubled `:`) would stand
  ## for the working directory. `ownPart` must not be empty.
  let caller = "CALLER_" & name
  @[
    caller & "=$(IFS=:; set -f; for e in ${" & name & "-}; " &
      "do [ -z \"$e\" ] || printf ':%s' \"$e\"; done)",
    "export " & name & "=\"" & ownPart & "$" & caller & "\"",
  ]

proc writeScriptCommand*(lines: openArray[string]; destination: string):
    string =
  ## The shell step that writes `lines` to `destination` (a shell word).
  var quoted: seq[string] = @[]
  for line in lines:
    quoted.add(quoteShellPosix(line))
  "printf '%s\\n' " & quoted.join(" ") & " > " & destination

const LauncherRootTools* = ["readlink"]
  ## What `launcherRootLines` runs beyond the shell's built-ins.
