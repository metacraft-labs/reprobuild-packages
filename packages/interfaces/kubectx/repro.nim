## kubectx -- switches the current kubectl context (cluster and user) by
## name, interactively or from the command line
## (https://github.com/ahmetb/kubectx).
##
## The canonical identity of the package. The command is `kubectx`; its
## companion `kubens` switches the current namespace.
##
## ## Realizations
##
## * Nix: the nixpkgs attribute `kubectx` (0.9.5 at the pinned revision),
##   which builds both commands.
## * Upstream's release archives for 0.11.0
##   (https://github.com/ahmetb/kubectx/releases/tag/v0.11.0), the Go
##   rewrite: `kubectx_v0.11.0_linux_<arch>.tar.gz`, each holding `kubectx`
##   and `LICENSE` at the top level, with no directory around them.
##   Upstream ships `kubens` in an archive of its own
##   (`kubens_v0.11.0_linux_<arch>.tar.gz`), and a slice fetches one
##   archive, so these slices realize `kubectx` alone.
## * From source: `packages/source/kubectx` builds the same 0.11.0, both
##   `kubectx` and `kubens`.
##
## Each SHA-256 below is the one upstream publishes in the release's
## `checksums.txt` (read 2026-12-10); each archive was also downloaded and
## hashed here, matched, and holds the declared executable at its top level.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  KubectxVersion = "0.11.0"
  KubectxBase = "https://github.com/ahmetb/kubectx/releases/download/v" &
    KubectxVersion & "/kubectx_v" & KubectxVersion & "_"

package kubectx:
  provisioning:
    nixPackage "nixpkgs#kubectx", executablePath = "bin/kubectx",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = KubectxBase & "linux_x86_64.tar.gz",
      sha256 = "08e031c54fbffb3f100e904e4eae94bba2730fedf4869921fda79e4d7a8f5d4c",
      archiveType = "tar.gz",
      executablePath = "kubectx",
      packageId = "kubectx@" & KubectxVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:kubectx@" & KubectxVersion &
        ":linux-x86_64:sha256:08e031c54fbffb3f100e904e4eae94bba2730fedf4869921fda79e4d7a8f5d4c",
      version = KubectxVersion

    tarball url = KubectxBase & "linux_arm64.tar.gz",
      sha256 = "1dac2072216689e773325cb7587b858ea7415706ebcf04e23bf80e7e70555340",
      archiveType = "tar.gz",
      executablePath = "kubectx",
      packageId = "kubectx@" & KubectxVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:kubectx@" & KubectxVersion &
        ":linux-aarch64:sha256:1dac2072216689e773325cb7587b858ea7415706ebcf04e23bf80e7e70555340",
      version = KubectxVersion
