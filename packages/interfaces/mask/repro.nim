## mask -- a task runner whose tasks are a Markdown file
## (jacobdeichert/mask). Each heading of a `maskfile.md` is a command, its
## code block the script that runs, in any language whose interpreter is on
## `PATH`.
##
## ## Realizations
##
## * Nix: `nixpkgs#mask` at the catalog's canonical nixpkgs pin.
## * Linux x86_64: upstream's release zip
##   `mask-<version>-x86_64-unknown-linux-musl.zip`, a static build that runs
##   whatever the host's libc. It holds `mask` under
##   `mask-<version>-x86_64-unknown-linux-musl/`, which `stripComponents = 1`
##   removes. The SHA-256 below is the one upstream publishes beside the zip
##   (`.zip.sha256`), and the zip downloaded from the GitHub release on
##   2026-12-10 matches it.
## * From source: `packages/source/mask` builds the same version.
##
## Every archive arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  MaskVersion = "0.11.7"
  MaskLinuxZip = "https://github.com/jacobdeichert/mask/releases/download/mask/" &
    MaskVersion & "/mask-" & MaskVersion & "-x86_64-unknown-linux-musl.zip"

package mask:
  provisioning:
    nixPackage "nixpkgs#mask", executablePath = "bin/mask",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = MaskLinuxZip,
      sha256 = "5c9fed48ecd6a9cbbf7332d67258930c0b2fcc18689850ce617b899c0eeae0c9",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "mask",
      packageId = "mask@" & MaskVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:mask@" & MaskVersion &
        ":linux-x86_64:sha256:5c9fed48ecd6a9cbbf7332d67258930c0b2fcc18689850ce617b899c0eeae0c9",
      version = MaskVersion
