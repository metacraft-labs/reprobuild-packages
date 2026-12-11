## todo.txt-cli, the `todo.sh` manager for a plain-text todo.txt file, from
## its upstream release.
##
## `todo.sh` is one Bash script: `todo.sh add "call mum"`, `todo.sh list`,
## `todo.sh do 1`, with priorities, contexts and projects kept as plain
## text in `todo.txt` and `done.txt`.
##
## ## What the version pins
##
## 2.15.0 (2026-11-30), the latest release. The fetch is the release
## archive upstream attaches to the GitHub release,
## `todo.txt_cli-2.15.0.tar.gz`. Upstream publishes no checksum for it; the
## SHA-256 below was computed over the archive downloaded on 2026-12-10.
## Its `todo.sh` is the `v2.15.0` tag's with the version stamped in, as
## upstream's `make build` writes it, and its `todo.cfg` and
## `todo_completion` are the tag's files unchanged.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64, then `todo.sh add` and `todo.sh list` in a scratch
## directory with the installed sample configuration.
##
## ## The install
##
## The release archive holds only the three files `make build` produces,
## not the Makefile, so the install is written out here: the layout of
## upstream's `make install`, which is also Nixpkgs' install phase.
##
## * `bin/todo.sh`, the script (mode 755).
## * `share/bash-completion/completions/todo.sh`, the Bash completion,
##   under the command's name as upstream installs it (Nixpkgs names it
##   `todo`), which is where bash-completion and `repro home apply` look.
## * `share/todo-txt-cli/todo.cfg`, the default configuration, under the
##   name the release archive gives it. `todo.sh` reads `~/.todo/config`
##   and the other per-user locations first, then the global file
##   `$TODOTXT_GLOBAL_CFG_FILE` (default `/etc/todo/config`), so a user
##   copies this file to `~/.todo/config` or a system profile points
##   `TODOTXT_GLOBAL_CFG_FILE` at it. Upstream's `make install` and Nixpkgs
##   put it at `etc/todo/config`, but a package published from this recipe
##   carries only its `bin` and `share` trees, so it would be lost there.
##
## Upstream's `make install` also probes whether the BUILD machine's `sed`
## edits in place and, if so, uncomments `TODOTXT_SED_COMMAND=sed` in the
## installed configuration. That describes the build host, not the machine
## the script runs on, and Nixpkgs skips it too, so the configuration is
## installed as upstream ships it; `todo.sh` picks its `sed` at run time.
##
## The script starts with `#!/usr/bin/env bash` and uses Bash arrays and
## indirect expansion, so Bash is its runtime dependency.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/to/todo-txt-cli` (2.13.0 at the time) fetches the
## same release archive and installs the same three files, the
## configuration under `share` for the reason above. Spack has no
## todo.txt package. Neither applies a patch or exposes a configuration
## option, so this recipe has none.

import repro_project_dsl

const
  TodoTxtCliVersion* = "2.15.0"
  TodoTxtCliSourceUrl* =
    "https://github.com/todotxt/todo.txt-cli/releases/download/v2.15.0/todo.txt_cli-2.15.0.tar.gz"
  TodoTxtCliSourceHash* =
    "f7b5da8e5c43cfc217efd62b874a7ab2a4b4d9db7c3567a1bdb54c807201ece2"
  TodoTxtCliSourceRepository* = "https://github.com/todotxt/todo.txt-cli"
  TodoTxtCliNativeBuildDeps* = [
    "sh",
    "mkdir",
    "cp",
    "chmod",
  ]
  TodoTxtCliRuntimeDeps* = [
    "bash",
  ]

package todoTxtCliSource:
  versions:
    "2.15.0":
      sourceRevision = "v2.15.0"
      sourceUrl = TodoTxtCliSourceUrl
      sourceRepository = TodoTxtCliSourceRepository

  fetch:
    url: TodoTxtCliSourceUrl
    sha256: TodoTxtCliSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `todo.sh`:
    build:
      shell "mkdir -p $out/bin $out/share/todo-txt-cli " &
        "$out/share/bash-completion/completions"
      shell "cp $extracted/todo.sh $out/bin/todo.sh && chmod 755 $out/bin/todo.sh"
      shell "cp $extracted/todo_completion " &
        "$out/share/bash-completion/completions/todo.sh"
      shell "cp $extracted/todo.cfg $out/share/todo-txt-cli/todo.cfg"
      shell "chmod 644 $out/share/bash-completion/completions/todo.sh " &
        "$out/share/todo-txt-cli/todo.cfg"

  runtimeDeps:
    "bash"
