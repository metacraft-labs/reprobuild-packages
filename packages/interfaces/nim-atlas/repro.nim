## nim-atlas -- Atlas, Nim's workspace and package cloner (nim-lang/atlas):
## it clones a project's dependencies, solves their version constraints and
## writes the ``nim.cfg`` paths and lock files a build uses. ``atlas-run``
## runs a project's nimble-style tasks.
##
## The canonical identity of the package. The catalog names it
## ``nim-atlas`` because plain ``atlas`` is other software (MongoDB's CLI,
## the database-schema tool).
##
## The one release-archive slice is upstream's own Linux x86_64 asset for
## 0.17.2, the latest release, ``atlas-linux-amd64.tar.gz``. It holds
## ``atlas-linux-amd64/{atlas,atlas-run,license.txt,readme.md}``, so the top
## directory is stripped. Both programs are dynamically linked against
## glibc, load OpenSSL when they start, and drive ``git``; none of that is
## inside the archive. Upstream publishes no checksum file, and its release
## workflow re-uploads assets on a re-run (``gh release upload
## --clobber``), so the digest pins the bytes downloaded on 2026-12-10.
## Nim's own release archives carry an older atlas (0.16.3 in Nim 2.4.2).
##
## The SHA-256 was computed over the downloaded asset, and two downloads
## agree. The from-source realization is ``packages/source/nim-atlas``.

import repro_project_dsl

const
  NimAtlasVersion = "0.17.2"
  NimAtlasArchive = "https://github.com/nim-lang/atlas/releases/download/" &
    NimAtlasVersion & "/atlas-linux-amd64.tar.gz"
  NimAtlasSha256 = "ca0748ca316b1fcfc1b58f0be8e148b22d87395ae8dfe5c0fc769c30a4765973"

package `nim-atlas`:
  provisioning:
    tarball url = NimAtlasArchive,
      sha256 = NimAtlasSha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "atlas",
      packageId = "nim-atlas@" & NimAtlasVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:nim-atlas@" & NimAtlasVersion &
        ":linux-x86_64:sha256:" & NimAtlasSha256,
      version = NimAtlasVersion,
      extraExecutable = "atlas-run"
