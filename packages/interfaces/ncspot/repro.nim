## ncspot -- ncspot, a terminal Spotify client (hrkfdn/ncspot).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The catalog's
## `spotify` is the vendor's desktop client; ncspot is a separate program
## that plays Spotify through librespot inside a terminal. Besides the
## release archive below, `packages/source/ncspot` builds the same version
## from its crate.
##
## The release asset is upstream's own for 1.5.1, as its `cd.yml` workflow
## names it: `ncspot-v1.5.1-linux-x86_64.tar.gz`, holding `./ncspot` at its
## root, so nothing is stripped. Upstream builds it on Ubuntu for
## `x86_64-unknown-linux-gnu` with the crate's default features (the
## PulseAudio backend among them), and it is linked dynamically: it loads
## `libpulse.so.0`, `libpulse-simple.so.0`, `libssl.so.3` and
## `libcrypto.so.3` from the host. Only the Linux x86_64 asset is pinned
## here.
##
## The SHA-256 below is upstream's own: the `.sha256` file published beside
## the asset, which equals the SHA-256 of the asset downloaded on
## 2026-12-10. The executable was inspected, not run.

import repro_project_dsl

const
  NcspotVersion = "1.5.1"
  NcspotBase = "https://github.com/hrkfdn/ncspot/releases/download/v" &
    NcspotVersion & "/ncspot-v" & NcspotVersion & "-"

package ncspot:
  provisioning:
    tarball url = NcspotBase & "linux-x86_64.tar.gz",
      sha256 = "cc9fa6a146efeaf2582c19ea05c7632bf97014274bfc9b3f2101a21176d0978b",
      archiveType = "tar.gz",
      executablePath = "ncspot",
      packageId = "ncspot@" & NcspotVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:ncspot@" & NcspotVersion &
        ":linux-x86_64:sha256:cc9fa6a146efeaf2582c19ea05c7632bf97014274bfc9b3f2101a21176d0978b",
      version = NcspotVersion
