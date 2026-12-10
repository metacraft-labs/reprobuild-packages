## delve -- the Go debugger (go-delve/delve). Its command is `dlv`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Two realizations:
##
## * Nix: the nixpkgs attribute `delve`, which installs `bin/dlv` (and a
##   `dlv-dap` link). The pinned nixpkgs carries 1.25.2.
## * Linux x86_64: upstream's release archive for 1.27.2,
##   `dlv_1.27.2_linux_amd64.tar.gz`, which holds `dlv` at its root beside
##   the licence and changelog, so nothing is stripped. Upstream builds it
##   with cgo on (for eBPF tracing), so the executable is dynamically linked
##   against the host's glibc. Its SHA-256 is the one upstream publishes in
##   the release's `checksums.txt` and matches the bytes downloaded on
##   2026-12-10. Upstream publishes release archives only for some tags (none
##   for 1.27.0 or 1.27.1).
##
## The from-source recipe `packages/source/delve` builds the same 1.27.2
## release, cgo-free and static.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  DelveVersion* = "1.27.2"
  DelveLinuxAmd64Sha256* =
    "30783eb68dc1598d965491cc97762270cd63ce13f09d0cac22faa7e3eafc1b9c"

package delve:
  provisioning:
    nixPackage "nixpkgs#delve", executablePath = "bin/dlv",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/go-delve/delve/releases/download/v" &
        DelveVersion & "/dlv_" & DelveVersion & "_linux_amd64.tar.gz",
      sha256 = DelveLinuxAmd64Sha256,
      archiveType = "tar.gz",
      executablePath = "dlv",
      version = DelveVersion,
      packageId = "delve@" & DelveVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:delve@" & DelveVersion &
        ":linux-x86_64:sha256:" & DelveLinuxAmd64Sha256
