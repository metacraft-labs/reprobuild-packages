## overmind -- Overmind (DarthSim/overmind), a Procfile process manager that
## runs each process in a tmux window, so a process can be attached to,
## restarted or stopped on its own.
##
## Overmind finds `tmux` only through PATH (it runs `tmux -V` before it
## starts anything) and fails without it. `overmind --version` does not need
## it. Each process runs from a generated script whose first line is
## `#!/usr/bin/env sh`.
##
## ## Realizations
##
## None from an archive. Upstream's Linux x86_64 build of 2.5.1
## (https://github.com/DarthSim/overmind/releases/tag/v2.5.1) is
## `overmind-v2.5.1-linux-amd64.gz`: one gzip-compressed executable with no
## archive around it. The engine unpacks tar, zip, tar.zst and 7z archives
## and copies `raw` executables, and a bare `.gz` is none of these, so a
## `tarball` arm cannot realize it. For whoever adds one later: its SHA-256,
## a17159b8e97d13f3679a4e8fbc9d4747f82d5af9f6d32597b72821378b5d0b6f, is the
## one upstream publishes beside it in
## `overmind-v2.5.1-linux-amd64.gz.sha256sum`, and it matches the file
## downloaded from the release on 2026-12-10.
##
## `packages/source/overmind` builds 2.5.1 from upstream's tag archive and
## declares `tmux` as its runtime dependency.

import repro_project_dsl

package overmind:
  discard
