## A launcher for `$out/bin/<command>` when the real command lives in the
## recipe's install tree, `$out/usr/bin/<command>`, and finds the files it
## needs from its own location there (bats-core's `bin/bats`, shellspec's
## `bin/shellspec`).
##
## The standard provider's from-source-custom convention stages
## `$out/bin/<command>` as one regular file, so a symbolic link there would be
## staged as a copy of the command alone, away from the tree it needs. (A
## recipe built through its own provider, as `repro build` builds it, stages
## nothing: its consumers use the install mirror, `install/usr`.) This
## launcher works from either place:
##
## - as `<root>/bin/<command>`, it runs `<root>/usr/bin/<command>`;
## - as the staged copy `<root>/<command>/<command>`, it runs
##   `<root>/install/usr/bin/<command>`, the install mirror beside it;
## - as the staged copy of a `repro build --target <triple>` build,
##   `<root>/<command>@<triple>/<command>`, it runs
##   `<root>/install@<triple>/usr/bin/<command>`, that build's mirror.
##
## It resolves its own path with `readlink -f`, through any symbolic links,
## and exits with status 127, running nothing, when it was started by a name
## without a `/`, when it does not resolve to a file in one of those three
## places, when a triple is empty or holds anything but letters, digits,
## `.`, `_` and `-`, when the root is empty, `/`, relative or holds a `:` or
## a control character such as a newline, when the command is not there, or
## when the command is the launcher itself. The recipe declares `readlink`
## as a runtime dependency.
##
## The action that writes it ends with `|| exit 1`: the engine runs a step
## as `set -e; <step>; touch <stamp>`, where a failure before the last
## command of an `&&` list would not stop it.

import std/[sequtils, strutils]

proc usrTreeLauncherLines*(command: string): seq[string] =
  ## The lines of the launcher for `command`. None holds a single quote, as
  ## `writeUsrTreeLauncher` quotes each with them.
  doAssert command.len > 0 and
    command.allIt(it in {'a' .. 'z', '0' .. '9', '-'})
  @[
    "#!/bin/sh",
    "case $0 in */*) ;; *) exit 127 ;; esac",
    "SELF=$(readlink -f -- \"$0\") || exit 127",
    "[ -f \"$SELF\" ] || exit 127",
    "TRIPLE=-",
    "case $SELF in",
    "  */bin/" & command & ") ROOT=${SELF%/bin/" & command & "}; TREE=usr ;;",
    "  */" & command & "/" & command & ") ROOT=${SELF%/" & command & "/" &
      command & "}; TREE=install/usr ;;",
    "  */" & command & "@*/" & command & ") STAGE=${SELF%/" & command &
      "}; STAGE=${STAGE##*/}; TRIPLE=${STAGE#" & command & "@}; " &
      "ROOT=${SELF%/*/" & command & "}; TREE=install@$TRIPLE/usr ;;",
    "  *) exit 127 ;;",
    "esac",
    "case $TRIPLE in \"\"|*[!A-Za-z0-9._-]*) exit 127 ;; esac",
    "case $ROOT in *:*|*[[:cntrl:]]*) exit 127 ;; /?*) ;; " &
      "*) exit 127 ;; esac",
    "TARGET=$ROOT/$TREE/bin/" & command,
    "[ -f \"$TARGET\" ] || exit 127",
    "[ \"$TARGET\" -ef \"$SELF\" ] && exit 127",
    "exec \"$TARGET\" \"$@\"",
  ]

proc writeUsrTreeLauncher*(command: string): string =
  ## The shell action that writes the launcher to `$out/bin/<command>`,
  ## replacing whatever is there, and makes it executable.
  let path = "\"$out/bin/" & command & "\""
  "mkdir -p \"$out/bin\" && rm -f " & path & " && printf '%s\\n' " &
    usrTreeLauncherLines(command).mapIt("'" & it & "'").join(" ") &
    " > " & path & " && chmod 0755 " & path & " || exit 1"
