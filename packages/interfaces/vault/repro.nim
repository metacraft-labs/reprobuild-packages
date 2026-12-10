## vault -- HashiCorp Vault, the secrets-management server and its client
## (`vault`), one executable for both.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## The one realization below is upstream's own Linux x86_64 release archive
## of 2.2.2, the latest stable release (releases.hashicorp.com and the
## `v2.2.2` tag, commit `c56e7e670bd8c79104c27b6c10138226538a6db2`). The zip
## holds the `vault` executable and `LICENSE.txt` at its root, so nothing is
## stripped. The SHA-256 is upstream's published
## checksum: the `linux_amd64` line of `vault_2.2.2_SHA256SUMS`, whose
## detached signature `vault_2.2.2_SHA256SUMS.72D7468F.sig` verifies against
## the HashiCorp Security key (fingerprint
## `C874 011F 0AB4 0511 0D02  1055 3436 5D94 72D7 468F`), and the archive
## downloaded on 2026-12-10 (186 540 423 bytes) hashes to it. Upstream
## publishes the same release for Linux arm64 and 386, macOS, FreeBSD and
## Windows; those are not pinned here.
##
## Vault is licensed under the Business Source License 1.1 (since 1.15.0),
## not an open-source licence: production use is allowed except offering
## Vault to third parties as a competing hosted or embedded product (the
## "Additional Use Grant" in `LICENSE.txt`). Nixpkgs marks it unfree for the
## same reason (`pkgs/by-name/va/vault`, `lib.licenses.bsl11`).
##
## The binary is static (its embedded build information records
## `CGO_ENABLED=0`). At run time it runs `getent passwd` to find the home
## directory when `HOME` is unset, which is why Nixpkgs puts glibc on its
## `PATH`; `vault ssh` uses `ssh` (and `sshpass`), and the server's memory
## locking needs `CAP_IPC_LOCK` or `disable_mlock`. The archive was checked
## against its digest; the binary was not run in the cloud sandbox.
##
## There is no from-source realization in this catalog yet: the source is
## published only as the git tag, and its `go.mod` requires Go 1.27.4, newer
## than any `go` the catalog provides. Upstream's release build
## (`make ci-build`) is `CGO_ENABLED=0 go build -tags ui` of the root package
## with `-X github.com/hashicorp/vault/version.GitCommit=...` and
## `...BuildDate=...`; without the `ui` tag, as Nixpkgs builds it, the server
## serves a stub page in place of the web UI, which needs a separate pnpm
## build. Nixpkgs' `tags = [ "vault" ]` and `-X .../sdk/version.*` flags have
## no effect at this version: no file in Vault's tree is gated on a `vault`
## tag, and the version variables live in `github.com/hashicorp/vault/version`.

import repro_project_dsl

const
  VaultVersion = "2.2.2"
  VaultBase = "https://releases.hashicorp.com/vault/" & VaultVersion &
    "/vault_" & VaultVersion & "_"

package vault:
  provisioning:
    tarball url = VaultBase & "linux_amd64.zip",
      sha256 = "5700edf139113609962fe371af7d2a53de8ecb720d545dc39b43de204515d3c4",
      archiveType = "zip",
      executablePath = "vault",
      packageId = "vault@" & VaultVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:vault@" & VaultVersion &
        ":linux-x86_64:sha256:5700edf139113609962fe371af7d2a53de8ecb720d545dc39b43de204515d3c4",
      version = VaultVersion
