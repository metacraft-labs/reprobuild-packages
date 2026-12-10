## ox -- curlpipe's independent terminal text editor, written in Rust and
## configured and extended in Lua.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is realized
## from source by `packages/source/ox`, and on Linux x86_64 from upstream's
## release binary below. nixpkgs packages it as `ox`. The `ox` crate on
## crates.io is an unrelated, yanked placeholder, not this editor.
##
## ## Realizations
##
## Upstream's 0.7.7 release (https://github.com/curlpipe/ox/releases/tag/0.7.7)
## ships the Linux x86_64 editor as a bare executable named `ox`, with no
## archive around it, so the slice is `archiveType = "raw"`. It is dynamically
## linked against glibc (it needs `GLIBC_2.39`; the catalog's glibc is 2.42),
## libm and libgcc_s. Upstream also publishes `.deb` and `.rpm` packages and
## macOS (`ox-macos`) and Windows (`ox.exe`) binaries, which are not pinned
## here.
##
## Upstream publishes no checksums. The SHA-256 below was computed over the
## file downloaded from the GitHub release on 2026-12-10.

import repro_project_dsl

const
  OxVersion = "0.7.7"
  OxLinuxX8664Sha256 =
    "3dcc26f2609517e486097494e5f36c022496330252386a7ff9ca49f14f336b25"

package ox:
  provisioning:
    tarball url = "https://github.com/curlpipe/ox/releases/download/" &
        OxVersion & "/ox",
      sha256 = OxLinuxX8664Sha256,
      archiveType = "raw",
      executablePath = "ox",
      packageId = "ox@" & OxVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:ox@" & OxVersion & ":linux-x86_64:sha256:" &
        OxLinuxX8664Sha256,
      version = OxVersion
