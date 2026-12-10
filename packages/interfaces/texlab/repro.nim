## texlab -- TexLab, the LaTeX language server.
##
## The canonical identity of the package, with the realizations a Linux
## x86_64 desktop can use today: the pinned nixpkgs' `texlab`, and
## upstream's own release archive for 5.26.0. `packages/source/texlab`
## builds the same release from its Cargo workspace.
##
## The Linux x86_64 archive is `texlab-x86_64-linux.tar.gz`, the glibc
## build, with the single `texlab` executable at its root, so nothing is
## stripped. Its SHA-256 was computed over the archive downloaded from the
## GitHub release (2026-12-10); upstream publishes no checksum file. Other
## platforms are not pinned yet.
##
## The arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TexlabVersion = "5.26.0"
  TexlabBase = "https://github.com/latex-lsp/texlab/releases/download/v" &
    TexlabVersion & "/texlab-"

package texlab:
  provisioning:
    nixPackage "nixpkgs#texlab", executablePath = "bin/texlab",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = TexlabBase & "x86_64-linux.tar.gz",
      sha256 = "8697bd5e479d4584b14b7eed5c320c80ec4e1d91ebefbb6801e6bf38e9971300",
      archiveType = "tar.gz",
      executablePath = "texlab",
      packageId = "texlab@" & TexlabVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:texlab@" & TexlabVersion &
        ":linux-x86_64:sha256:8697bd5e479d4584b14b7eed5c320c80ec4e1d91ebefbb6801e6bf38e9971300",
      version = TexlabVersion
