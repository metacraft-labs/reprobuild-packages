## hugo — the static site generator (gohugoio/hugo).
##
## Version 0.172.0, the latest stable release. The Linux x86_64 asset is the
## standard edition, `hugo_0.172.0_linux-amd64.tar.gz`, with `hugo` at the
## archive root, so nothing is stripped. Since 0.172.0 upstream's `extended`
## archive for this platform is the same file (the two names share one
## digest in the checksum list); the `withdeploy` edition, which adds the
## cloud-storage `hugo deploy` command, is a separate archive and is not
## realized here.
##
## The SHA-256 below is upstream's, from `hugo_0.172.0_checksums.txt` of the
## release, and matched the downloaded asset (2026-12-10). Not built in the
## cloud sandbox: this slice is a download, not a build.
##
## There is no `packages/source/hugo` recipe yet. The Go recipes here fetch
## the upstream tag archive, and its digest could not be taken from the
## environment this interface was written in.
##
## The Nix realization follows the catalog's shared nixpkgs pin, which
## carries 0.152.2 and builds it with the `withdeploy` tag, so the two
## realizations also differ by that command.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  HugoVersion = "0.172.0"
  HugoBase = "https://github.com/gohugoio/hugo/releases/download/v" &
    HugoVersion & "/hugo_" & HugoVersion & "_"

package hugo:
  provisioning:
    nixPackage "nixpkgs#hugo", executablePath = "bin/hugo",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = HugoBase & "linux-amd64.tar.gz",
      sha256 = "6c945801f805c730c37dfc6ab98a06f98bd75f105bb5f9d8ce8ad4c1b7f15034",
      archiveType = "tar.gz",
      executablePath = "hugo",
      version = HugoVersion,
      packageId = "hugo@" & HugoVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:hugo@" & HugoVersion &
        ":linux-x86_64:sha256:6c945801f805c730c37dfc6ab98a06f98bd75f105bb5f9d8ce8ad4c1b7f15034"
