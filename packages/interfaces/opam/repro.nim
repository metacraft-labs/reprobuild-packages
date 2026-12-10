## opam -- opam, the OCaml package manager.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Realizations:
##
## * Linux x86_64: upstream's release binary for 2.6.1, a single statically
##   linked x86_64 ELF with no archive around it (`archiveType = "raw"`),
##   renamed to `opam` on realization. Upstream's installer script
##   (`shell/install.sh`) publishes a SHA-512 for it; the SHA-256 below was
##   computed over the downloaded file, whose SHA-512 matches that record
##   (2026-12-10).
## * Elsewhere: `packages/source/opam` builds it from source; any other host
##   realizes it from PATH or reports it missing.
##
## Sandboxing is a run-time choice: `opam init` sandboxes package builds
## with bubblewrap on Linux, and `opam init --disable-sandboxing` is the
## option on a host without it.

import repro_project_dsl

const
  OpamVersion = "2.6.1"
  OpamBase = "https://github.com/ocaml/opam/releases/download/" &
    OpamVersion & "/opam-" & OpamVersion & "-"

package opam:
  executable opam:
    discard

  provisioning:
    tarball url = OpamBase & "x86_64-linux",
      sha256 = "b533d393a6967150d6ef41cb3d71e147e93ecbabeb59e921aa412c0ae79ebe3d",
      archiveType = "raw",
      executablePath = "opam",
      packageId = "opam@" & OpamVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:opam@" & OpamVersion &
        ":linux-x86_64:sha256:b533d393a6967150d6ef41cb3d71e147e93ecbabeb59e921aa412c0ae79ebe3d"
