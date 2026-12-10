## ijq -- interactive jq: a TUI that runs a jq filter as it is typed
## (gpanders/ijq, developed on Codeberg).
##
## ijq runs the `jq` executable to evaluate the filter, found on `PATH`
## unless `-jqbin` or the `jq-bin` setting names another. The release
## archive does not carry it, and an interface arm declares no run-time
## dependencies, so a profile that realizes ijq from the archive needs `jq`
## beside it. The from-source realization (`packages/source/ijq`, `ijqSource`)
## declares it.
##
## ## Realizations
##
## * Nix: `nixpkgs#ijq` at the catalog's shared nixpkgs pin, which carries
##   1.2.0; nixpkgs wraps it with `jq` on `PATH`. The release archive below
##   and the from-source realization are 1.4.2.
## * Linux x86_64: upstream's static build from the v1.4.2 release on
##   Codeberg, `ijq-1.4.2-linux-amd64.tar.gz`. It holds `ijq`, `ijq.1` and
##   `COPYING` under `ijq-1.4.2/`, which `stripComponents = 1` removes.
##   Upstream's builds for other platforms are not pinned here.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## Upstream publishes no checksum for its release archives. The SHA-256
## below was computed over the archive downloaded from Codeberg
## (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  IjqVersion = "1.4.2"

package ijq:
  provisioning:
    nixPackage "nixpkgs#ijq", executablePath = "bin/ijq",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://codeberg.org/gpanders/ijq/releases/download/v" &
        IjqVersion & "/ijq-" & IjqVersion & "-linux-amd64.tar.gz",
      sha256 = "1bf355f7ce1b2c3c7e21f2fe99bfaa3e9c62904663d58c6079f4597211f0b3be",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "ijq",
      packageId = "ijq@" & IjqVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:ijq@" & IjqVersion &
        ":linux-x86_64:sha256:1bf355f7ce1b2c3c7e21f2fe99bfaa3e9c62904663d58c6079f4597211f0b3be",
      version = IjqVersion
