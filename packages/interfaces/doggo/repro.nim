## doggo -- a command-line DNS client (mr-karan/doggo), with DoH, DoT, DoQ
## and DNSCrypt.
##
## The canonical identity of the package. The slice below realizes it from
## upstream's own Linux x86_64 release archive. There is no source recipe
## yet: see `packages/source` for the packages that have one.
##
## Version 1.4.2 (tag `v1.4.2`), the version nixpkgs carries. The archive
## `doggo-linux-x86_64.tar.gz` holds the statically linked `doggo` at its
## root beside `LICENSE` and `README.md`, so nothing is stripped. Its
## SHA-256 is the one upstream publishes in `doggo_1.4.2_checksums.txt`
## for the release; the archive downloaded from the release (2026-12-10)
## was hashed and matched it. The binary was not run.

import repro_project_dsl

const
  DoggoVersion = "1.4.2"
  DoggoBase = "https://github.com/mr-karan/doggo/releases/download/v" &
    DoggoVersion & "/doggo-"

package doggo:
  provisioning:
    tarball url = DoggoBase & "linux-x86_64.tar.gz",
      sha256 = "634d88c92e1e98a8e5f6bc9758ca39a797f4237e4c542156e48c441be702742c",
      archiveType = "tar.gz",
      executablePath = "doggo",
      packageId = "doggo@" & DoggoVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:doggo@" & DoggoVersion &
        ":linux-x86_64:sha256:634d88c92e1e98a8e5f6bc9758ca39a797f4237e4c542156e48c441be702742c"
