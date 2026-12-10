## efm-langserver -- a general-purpose language server that runs linters
## and formatters and reports their output over LSP.
##
## The canonical identity of the package, with the realizations a Linux
## x86_64 desktop can use today: the pinned nixpkgs' `efm-langserver`, and
## upstream's own release archive for 0.0.58.
##
## The Linux x86_64 archive is `efm-langserver_v0.0.58_linux_amd64.tar.gz`,
## a static Go build. It holds `efm-langserver`, `LICENSE` and `README.md`
## under `efm-langserver_v0.0.58_linux_amd64/`, which `stripComponents = 1`
## removes. Its SHA-256 was computed over the archive downloaded from the
## GitHub release (2026-12-10); upstream publishes no checksum file. Other
## platforms are not pinned yet.
##
## The arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  EfmLangserverVersion = "0.0.58"
  EfmLangserverBase =
    "https://github.com/mattn/efm-langserver/releases/download/v" &
    EfmLangserverVersion & "/efm-langserver_v" & EfmLangserverVersion & "_"

package `efm-langserver`:
  provisioning:
    nixPackage "nixpkgs#efm-langserver", executablePath = "bin/efm-langserver",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = EfmLangserverBase & "linux_amd64.tar.gz",
      sha256 = "5ef5c478f2be2cfd2179c2c63cb2f6edf0c406d6071e71c973a1df073976141c",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "efm-langserver",
      packageId = "efm-langserver@" & EfmLangserverVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:efm-langserver@" & EfmLangserverVersion &
        ":linux-x86_64:sha256:5ef5c478f2be2cfd2179c2c63cb2f6edf0c406d6071e71c973a1df073976141c",
      version = EfmLangserverVersion
