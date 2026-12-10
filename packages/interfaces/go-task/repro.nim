## go-task -- Task (go-task/task), the task runner that reads a `Taskfile.yml`.
##
## The package is `go-task` and its command is `task`, the name upstream
## installs. The package is not called `task` because that name already
## belongs to Taskwarrior in nixpkgs, Homebrew and Spack. The nixpkgs
## attribute for this tool is `go-task`, as it is here.
##
## ## Realizations
##
## Upstream's release archive for 3.55.0
## (https://github.com/go-task/task/releases/tag/v3.55.0) for Linux x86_64,
## `task_linux_amd64.tar.gz`. It has no top-level directory: `task` (a
## static executable) sits at its root beside `LICENSE`, `README.md` and a
## `completion/` tree, so no component is stripped. Only Linux x86_64 is
## pinned; upstream also builds Linux arm64, macOS and Windows archives.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The SHA-256 below is the one upstream publishes for this asset in
## `task_checksums.txt`, and it matches the archive downloaded from the
## release (2026-12-10).
##
## `packages/source/go-task` builds the same version from upstream's tag
## archive.

import repro_project_dsl

const
  GoTaskVersion = "3.55.0"
  GoTaskBase = "https://github.com/go-task/task/releases/download/v" &
    GoTaskVersion & "/task_"

package `go-task`:
  provisioning:
    tarball url = GoTaskBase & "linux_amd64.tar.gz",
      sha256 = "82ed42072d958476ee5da1619366bcc6bff06cc567eb1403e83be3b03a21dd03",
      archiveType = "tar.gz",
      executablePath = "task",
      packageId = "go-task@" & GoTaskVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:go-task@" & GoTaskVersion &
        ":linux-x86_64:sha256:82ed42072d958476ee5da1619366bcc6bff06cc567eb1403e83be3b03a21dd03",
      version = GoTaskVersion
