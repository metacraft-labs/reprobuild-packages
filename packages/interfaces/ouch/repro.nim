## ouch -- ouch, "Obvious Unified Compression Helper", one command that
## compresses, decompresses and lists zip, tar, gz, bz2, bz3, xz, lzma, lz4,
## sz, zst, br, 7z and rar (ouch-org/ouch).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Realizations:
##
## * Linux x86_64: upstream's release archive for 0.8.3,
##   `ouch-x86_64-unknown-linux-musl.tar.gz`, a statically linked musl build.
##   Its top directory, `ouch-x86_64-unknown-linux-musl/`, is stripped, which
##   leaves `ouch` at the root beside `LICENSE`, `README.md`, `completions/`
##   and `man/`. Upstream builds it with its default features, so this binary
##   includes the non-free `unrar` extractor; the source recipe leaves that
##   off by default.
## * Everywhere else: `packages/source/ouch` builds it from the crates.io
##   release archive.
##
## Upstream publishes no checksum file for its release archives, so the
## SHA-256 below was computed over the archive downloaded from the GitHub
## release (2026-12-10). The binary inside was not run.

import repro_project_dsl

const
  OuchVersion = "0.8.3"
  OuchLinuxX8664Sha256 =
    "eaab9b997a823f584557ac5f85205105ae577a4c4fbd23926b686469cfa19881"

package ouch:
  provisioning:
    tarball url = "https://github.com/ouch-org/ouch/releases/download/" &
        OuchVersion & "/ouch-x86_64-unknown-linux-musl.tar.gz",
      sha256 = OuchLinuxX8664Sha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      version = OuchVersion,
      executablePath = "ouch",
      packageId = "ouch@" & OuchVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:ouch@" & OuchVersion &
        ":linux-x86_64:sha256:" & OuchLinuxX8664Sha256
