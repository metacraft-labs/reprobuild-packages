## doggo — a command-line DNS client (mr-karan/doggo).
##
## The canonical identity of the package. The catalog has no source
## realization of it yet: 1.4.2 declares `go 1.27.3` in its `go.mod`, newer
## than the catalog's Go toolchain.
##
## The Linux x86_64 archive is upstream's 1.4.2 build,
## `doggo-linux-x86_64.tar.gz`, which holds `doggo` at its root beside
## `README.md` and `LICENSE`. Upstream builds it with cgo off, so it is
## static. Its SHA-256 is the one upstream publishes in
## `doggo_1.4.2_checksums.txt`; the asset downloaded on 2026-12-10 hashes to
## the same value.
##
## The Nix realization follows the catalog's shared nixpkgs pin, which
## carries doggo 1.1.2, not 1.4.2.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  DoggoVersion = "1.4.2"

package doggo:
  provisioning:
    nixPackage "nixpkgs#doggo", executablePath = "bin/doggo",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/mr-karan/doggo/releases/download/v" &
        DoggoVersion & "/doggo-linux-x86_64.tar.gz",
      sha256 = "634d88c92e1e98a8e5f6bc9758ca39a797f4237e4c542156e48c441be702742c",
      archiveType = "tar.gz",
      executablePath = "doggo",
      packageId = "doggo@" & DoggoVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:doggo@" & DoggoVersion &
        ":linux-x86_64:sha256:634d88c92e1e98a8e5f6bc9758ca39a797f4237e4c542156e48c441be702742c"
