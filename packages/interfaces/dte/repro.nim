## dte -- dte, a small, configurable terminal text editor
## (gitlab.com/craigbarnes/dte).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source recipe `packages/source/dte` builds the same release. Nixpkgs
## carries the same program as the attribute `dte`.
##
## ## Realizations
##
## Upstream publishes a static Linux x86_64 build of 1.11.1 beside the
## source tarball: `dte-1.11.1-linux-x86_64.tar.gz` holds `dte` and the
## three man pages under `docs/`, with no enclosing directory, so nothing is
## stripped. The SHA-256 below is the one upstream lists in
## https://craigbarnes.gitlab.io/dist/dte/dte-sha256sums.txt, and it matches
## the archive downloaded on 2026-12-10. The arm declares its `version`, so
## ranged uses (`"dte >=1.11"`) are offered it.

import repro_project_dsl

const
  DteVersion = "1.11.1"
  DteLinuxX64Sha256 =
    "8e3bd7ca502a0583801afb180017a7e92aa0e390f28836e2bb70c01f57548c09"

package dte:
  provisioning:
    tarball url = "https://craigbarnes.gitlab.io/dist/dte/dte-" & DteVersion &
        "-linux-x86_64.tar.gz",
      sha256 = DteLinuxX64Sha256,
      archiveType = "tar.gz",
      stripComponents = 0,
      executablePath = "dte",
      packageId = "dte@" & DteVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dte@" & DteVersion &
        ":linux-x86_64:sha256:" & DteLinuxX64Sha256,
      version = DteVersion
