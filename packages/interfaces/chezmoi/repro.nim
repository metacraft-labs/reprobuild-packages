## chezmoi -- manages dotfiles across multiple machines
## (https://www.chezmoi.io/, https://github.com/twpayne/chezmoi).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It publishes
## one command, `chezmoi`.
##
## ## Realizations
##
## * `packages/source/chezmoi` builds 2.75.0 from upstream's source archive
##   with the catalog's Go.
## * Linux x86_64: upstream's release archive
##   `chezmoi_2.75.0_linux-musl_amd64.tar.gz`, a static (musl) build that
##   runs on any Linux. It holds `chezmoi`, `LICENSE`, `README.md` and the
##   generated shell completions at its top level, so nothing is stripped.
##   Its SHA-256 is the one upstream's `chezmoi_2.75.0_checksums.txt` lists
##   for it (the checksum file's cosign signature verified against upstream's
##   `chezmoi_cosign.pub`), and the downloaded archive matches it
##   (2026-12-10). The glibc build of the same release
##   (`chezmoi_2.75.0_linux_amd64.tar.gz`) is not pinned: it is dynamically
##   linked against the host's C library, which the static build avoids.
##
## Upstream also publishes macOS, Windows and other Linux architectures; they
## are not pinned here.

import repro_project_dsl

const
  ChezmoiVersion = "2.75.0"
  ChezmoiBase = "https://github.com/twpayne/chezmoi/releases/download/v" &
    ChezmoiVersion & "/chezmoi_" & ChezmoiVersion & "_"

package chezmoi:
  provisioning:
    tarball url = ChezmoiBase & "linux-musl_amd64.tar.gz",
      sha256 = "5117ee4996fd161b4c0cf581f082f1c5c9277a5cfedc858c280a11a00ce71649",
      archiveType = "tar.gz",
      executablePath = "chezmoi",
      packageId = "chezmoi@" & ChezmoiVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:chezmoi@" & ChezmoiVersion &
        ":linux-x86_64:sha256:5117ee4996fd161b4c0cf581f082f1c5c9277a5cfedc858c280a11a00ce71649",
      version = ChezmoiVersion

  executable chezmoi:
    discard
