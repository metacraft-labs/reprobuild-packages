## jnv -- an interactive JSON viewer with a live jq filter (ynqa/jnv).
##
## ## Realizations
##
## * Nix: `nixpkgs#jnv` at the catalog's shared nixpkgs pin, which carries
##   0.6.1; the release archive below and the from-source realization
##   (`packages/source/jnv`, `jnvSource`) are 0.7.1.
## * Linux x86_64: upstream's static musl build from the v0.7.1 GitHub
##   release, `jnv-x86_64-unknown-linux-musl.tar.xz`. It holds `jnv`,
##   `LICENSE` and `README.md` under `jnv-x86_64-unknown-linux-musl/`, which
##   `stripComponents = 1` removes. The `-unknown-linux-gnu` build is not
##   pinned: it needs glibc 2.34 or later, and the musl one runs on any
##   Linux x86_64. Upstream's builds for other platforms are not pinned
##   here.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The SHA-256 below is upstream's own: it is the line for this asset in the
## `sha256.sum` file published on the same release, and the download matched
## it (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  JnvVersion = "0.7.1"
  JnvBase = "https://github.com/ynqa/jnv/releases/download/v" & JnvVersion &
    "/jnv-"

package jnv:
  provisioning:
    nixPackage "nixpkgs#jnv", executablePath = "bin/jnv",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = JnvBase & "x86_64-unknown-linux-musl.tar.xz",
      sha256 = "43bc90e8875f10790e2e69adba5dcc48cff393d0ebc59b9947449feb349b42e8",
      archiveType = "tar.xz",
      stripComponents = 1,
      executablePath = "jnv",
      packageId = "jnv@" & JnvVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:jnv@" & JnvVersion &
        ":linux-x86_64:sha256:43bc90e8875f10790e2e69adba5dcc48cff393d0ebc59b9947449feb349b42e8",
      version = JnvVersion
