## `trash-cli` from source: the command-line interface to the freedesktop.org
## trash can.
##
## Upstream: https://github.com/andreafrancia/trash-cli. Pure Python. Its six
## commands (`trash`, `trash-put`, `trash-list`, `trash-restore`,
## `trash-empty`, `trash-rm`) are thin scripts that import `trashcli`, so the
## package is copied into the prefix with its two runtime modules beside it and
## each command gets a relocatable launcher, the way `meson` and `searxng`
## are installed: no packaging frontend runs.
##
## ## What the version pins
##
## 0.26.9.29, upstream's latest release, from its PyPI sdist. The SHA-256 is
## the one PyPI publishes for the file, and it matched the bytes downloaded
## on 2026-12-10. Built in the cloud sandbox (V2): a path-mode `repro build`
## with `python-six` and `python-psutil` built from their recipes; every
## command but `trash-rm` (which has no version flag) reports 0.26.9.29, and
## a put / list / rm round trip worked.
##
## ## Dependencies
##
## On Python >=3.10 upstream requires exactly `six` and `psutil`
## (`setup.cfg`), as Nixpkgs' build does; `typing` and `typing_extensions`
## apply only to older interpreters. Both are catalog modules
## (`python-six`, `python-psutil`) whose commands print their module roots;
## the build copies them into this prefix, so the launchers need nothing on
## `PYTHONPATH`. psutil's extension is built for the build's `python3`, which
## is therefore also the interpreter this prefix runs on. Nixpkgs has no
## options for trash-cli and Spack has no package; the optional `shtab`
## completion generator (Nixpkgs runs it after install) is not installed.
##
## ## What is installed
##
## The six commands, the `trashcli` package under `share/trash-cli`, and the
## six man pages.

import repro_project_dsl

const
  TrashCliVersion* = "0.26.9.29"
  TrashCliSourceUrl* =
    "https://files.pythonhosted.org/packages/source/t/trash-cli/trash_cli-" &
    TrashCliVersion & ".tar.gz"
  TrashCliSourceSha256* =
    "2ca3300fd9f3b0334cb3f576a3ec95ced8593cc729df4332608d69a28eb50fb0"
  TrashCliCommands* = ["trash", "trash-put", "trash-list", "trash-restore",
    "trash-empty", "trash-rm"]

proc trashCliLauncherCommand*(command: string): string =
  ## The shell action that writes `bin/<command>`: upstream's script for the
  ## command, run with this prefix's module tree first on the path.
  "printf '#!/bin/sh\\nTRASH_BIN_DIR=${0%%/*}\\n" &
    "[ \"$TRASH_BIN_DIR\" = \"$0\" ] && TRASH_BIN_DIR=.\\n" &
    "TRASH_ROOT=$(CDPATH= cd -- \"$TRASH_BIN_DIR/../share/trash-cli\" && pwd)\\n" &
    "PYTHONPATH=\"$TRASH_ROOT${PYTHONPATH:+:$PYTHONPATH}\" " &
    "exec python3 \"$TRASH_ROOT/scripts/" & command & "\" \"$@\"\\n' > $out/bin/" &
    command

package trashCliSource:
  versions:
    "0.26.9.29":
      sourceRevision = TrashCliVersion
      sourceUrl = TrashCliSourceUrl
      sourceRepository = "https://github.com/andreafrancia/trash-cli"

  fetch:
    url: TrashCliSourceUrl
    sha256: TrashCliSourceSha256
    # The sdist's single top directory is `trash_cli-0.26.9.29/`.
    extractStrip: 1

  nativeBuildDeps:
    # Each prints its module root; both are copied into this prefix.
    "python-six"
    "python-psutil"
    "sh"
    "mkdir"
    "cp"
    "chmod"
    # The fetch: download, verify, unpack.
    "curl"
    "tar"
    "gzip"
    "sha256sum"
    "mv"
    "rm"

  executable `trash-put`:
    build:
      shell "mkdir -p $out/bin $out/share/trash-cli/scripts $out/share/man/man1"
      shell "cp -r $extracted/trashcli $out/share/trash-cli/"
      shell "cd $extracted && cp trash trash-put trash-list trash-restore " &
        "trash-empty trash-rm $out/share/trash-cli/scripts/"
      shell "for dep in python-six python-psutil; do " &
        "root=$($dep); cp -r \"$root\"/. $out/share/trash-cli/; done"
      shell "cp $extracted/man/man1/*.1 $out/share/man/man1/"
      for command in TrashCliCommands:
        shell trashCliLauncherCommand(command)
      shell "cd $out/bin && chmod +x trash trash-put trash-list trash-restore " &
        "trash-empty trash-rm"

  runtimeDeps:
    "python3 >=3.8"
