## fclones -- the duplicate file finder and remover (pkolaczk/fclones):
## groups identical files by size, prefix, suffix and full content hash, and
## can then remove, link, move or deduplicate the redundant copies.
##
## ## Realizations
##
## * Linux x86_64: upstream's static (musl) release archive for 0.35.0,
##   `fclones-0.35.0-linux-musl-x86_64.tar.gz`
##   (https://github.com/pkolaczk/fclones/releases/tag/v0.35.0), chosen over
##   the glibc build so the binary runs whatever the host's C library. The
##   archive holds the single file
##   `target/x86_64-unknown-linux-musl/release/fclones`, which
##   `stripComponents = 3` brings to the prefix root. Its SHA-256 was
##   computed over the downloaded archive (2026-12-10); upstream publishes no
##   checksum of its own. The binary reports `fclones 0.35.0`.
## * Everywhere: the from-source recipe `packages/source/fclones` builds the
##   same version from its crates.io release.
##
## The arm declares its `version`, because the engine offers an arm without
## one only to uses that name no version range.

import repro_project_dsl

const
  FclonesVersion = "0.35.0"
  FclonesLinuxX64Sha256 =
    "9eae0466e5b78871cf25822e503ee9efbfa28dc36cc167060c4a4920306389ac"

package fclones:
  versions:
    "0.35.0":
      sourceRepository = "https://github.com/pkolaczk/fclones"

  executable fclones:
    discard

  provisioning:
    tarball url = "https://github.com/pkolaczk/fclones/releases/download/v" &
        FclonesVersion & "/fclones-" & FclonesVersion & "-linux-musl-x86_64.tar.gz",
      sha256 = FclonesLinuxX64Sha256,
      archiveType = "tar.gz",
      stripComponents = 3,
      executablePath = "fclones",
      packageId = "fclones@" & FclonesVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:fclones@" & FclonesVersion &
        ":linux-x86_64:sha256:" & FclonesLinuxX64Sha256,
      version = FclonesVersion
