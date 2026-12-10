## crane -- a command-line tool for interacting with remote container images
## and registries (google/go-containerregistry): pull, push, copy, inspect
## manifests and configs, list tags and flatten images, without a daemon.
##
## ## Realizations
##
## * Linux x86_64: upstream's goreleaser archive for 0.22.1,
##   `go-containerregistry_Linux_x86_64.tar.gz`. It holds `crane`, `gcrane`
##   (the Google Container Registry variant) and `krane` (crane with the
##   Kubernetes keychain) at its top level, with no wrapper directory, plus
##   `LICENSE` and `README.md`. This package is `crane`, so realization
##   prunes the other two commands. All three are static (`CGO_ENABLED=0`).
## * Any host with Go: `packages/source/crane` builds `crane` from the same
##   release's source archive.
##
## Upstream publishes the same archive for other Linux, macOS and Windows
## targets; only Linux x86_64 is pinned here.
##
## The SHA-256 below is upstream's: the `go-containerregistry_Linux_x86_64.tar.gz`
## line of the release's `checksums.txt`. The archive downloaded from the
## release matches it (2026-12-10).

import repro_project_dsl

const
  CraneVersion = "0.22.1"
  CraneBase =
    "https://github.com/google/go-containerregistry/releases/download/v" &
    CraneVersion & "/go-containerregistry_"

package crane:
  provisioning:
    tarball url = CraneBase & "Linux_x86_64.tar.gz",
      sha256 = "0ab7a1d6932a213aed964ce97666c3077fe691c8606413674a8b3e0b9ec4cda0",
      archiveType = "tar.gz",
      executablePath = "crane",
      # The two other commands of the archive; this package is `crane`.
      prune = "gcrane",
      prune = "krane",
      packageId = "crane@" & CraneVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:crane@" & CraneVersion &
        ":linux-x86_64:sha256:0ab7a1d6932a213aed964ce97666c3077fe691c8606413674a8b3e0b9ec4cda0",
      version = CraneVersion
