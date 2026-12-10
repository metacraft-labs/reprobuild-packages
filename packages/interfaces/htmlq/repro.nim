## htmlq -- htmlq, which extracts content from HTML with CSS selectors, as
## jq does from JSON (mgdm/htmlq).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe under `packages/source/htmlq` builds it from the crates.io
## release, and the nixpkgs attribute of the same name is `htmlq`.
##
## The Linux x86_64 archive is upstream's own for 0.4.0,
## `htmlq-x86_64-linux.tar.gz`, holding `htmlq` at the archive's root, so
## nothing is stripped. Upstream publishes no checksum file beside it, so
## the SHA-256 below was computed over the bytes downloaded from that URL
## (2026-12-10). That binary was run and reports `htmlq 0.4.0`.
##
## Unlike the other archives in this family, the binary is not static: it
## links glibc 2.29 or newer dynamically through
## `/lib64/ld-linux-x86-64.so.2`, so it runs on a glibc distribution as it
## is and, on a host without that loader path, only after the dynamic
## loader is provided or patched in. The source recipe has no such
## constraint. Only the Linux x86_64 arm is pinned here.

import repro_project_dsl

const
  HtmlqArchiveVersion = "0.4.0"
  HtmlqReleaseBase = "https://github.com/mgdm/htmlq/releases/download/v" &
    HtmlqArchiveVersion & "/htmlq-"

package htmlq:
  provisioning:
    tarball url = HtmlqReleaseBase & "x86_64-linux.tar.gz",
      sha256 = "4f63c8d9d835aa1f18f472da2eb5fc88295ede6aebcc7949fd428403707fc74a",
      archiveType = "tar.gz",
      executablePath = "htmlq",
      packageId = "htmlq@" & HtmlqArchiveVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:htmlq@" & HtmlqArchiveVersion &
        ":linux-x86_64:sha256:4f63c8d9d835aa1f18f472da2eb5fc88295ede6aebcc7949fd428403707fc74a"
