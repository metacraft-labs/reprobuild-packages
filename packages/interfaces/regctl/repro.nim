## regctl -- the registry CLI of regclient (regclient/regclient): inspects,
## copies, retags, deletes and exports images, manifests, blobs and
## artifacts in OCI and Docker registries, without a daemon.
##
## regclient also builds `regsync` (a mirroring service) and `regbot` (a
## scripted registry bot) from the same module; this package is the CLI.
##
## ## Realizations
##
## * Linux x86_64: upstream's release binary for 0.12.0,
##   `regctl-linux-amd64`, a single statically linked executable with no
##   archive around it (`archiveType = "raw"`), renamed to `regctl` on
##   realization.
## * Any host with Go: `packages/source/regctl` builds the same release from
##   upstream's tag.
##
## Upstream publishes the same binary for other Linux, macOS, FreeBSD and
## Windows targets; only Linux x86_64 is pinned here.
##
## The SHA-256 below was computed over the binary downloaded from the
## release (2026-12-10). Upstream publishes no checksums file; it signs each
## binary with cosign instead, and the Sigstore bundle it publishes for this
## one (`regctl-linux-amd64.sigstore.json`, inside the release's
## `metadata.tgz`) records the same SHA-256 as the signed digest.

import repro_project_dsl

const
  RegctlVersion = "0.12.0"
  RegctlBase = "https://github.com/regclient/regclient/releases/download/v" &
    RegctlVersion & "/regctl-"

package regctl:
  provisioning:
    tarball url = RegctlBase & "linux-amd64",
      sha256 = "5d29de7d03b04b50e03d7504bf57430d0d0cb434ffa126989b09960f1b0180e4",
      archiveType = "raw",
      executablePath = "regctl",
      packageId = "regctl@" & RegctlVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:regctl@" & RegctlVersion &
        ":linux-x86_64:sha256:5d29de7d03b04b50e03d7504bf57430d0d0cb434ffa126989b09960f1b0180e4",
      version = RegctlVersion
