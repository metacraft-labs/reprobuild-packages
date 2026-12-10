## joshuto -- a ranger-like terminal file manager written in Rust
## (https://github.com/kamiyaa/joshuto).
##
## ## Realizations
##
## Upstream's Linux x86_64 release archive for 0.9.9
## (https://github.com/kamiyaa/joshuto/releases/tag/v0.9.9). Upstream
## publishes a glibc build and a musl build; the musl one is pinned
## because it is a static executable (static-pie) and so runs on any Linux
## x86_64 host, the way the other Linux release-archive arms in this catalog
## do. It holds `joshuto` under `joshuto-v0.9.9-x86_64-unknown-linux-musl/`,
## which `stripComponents = 1` removes. The archives upstream publishes for
## other platforms are not pinned here.
##
## The SHA-256 below was computed over the archive downloaded from the
## GitHub release and matches the `.sha256sum` file upstream publishes
## beside it (2026-12-10); the extracted `joshuto --version` reports
## `joshuto-0.9.9`.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The from-source realization, at the same version, is
## `packages/source/joshuto`.

import repro_project_dsl

const
  JoshutoVersion = "0.9.9"
  JoshutoLinuxX64Url =
    "https://github.com/kamiyaa/joshuto/releases/download/v" &
    JoshutoVersion & "/joshuto-v" & JoshutoVersion &
    "-x86_64-unknown-linux-musl.tar.gz"

package joshuto:
  provisioning:
    tarball url = JoshutoLinuxX64Url,
      sha256 = "5227f2b094e2afa0044e81bf27366dd1cde0662b497765cd381cee9d73933257",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "joshuto",
      packageId = "joshuto@" & JoshutoVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:joshuto@" & JoshutoVersion &
        ":linux-x86_64:sha256:5227f2b094e2afa0044e81bf27366dd1cde0662b497765cd381cee9d73933257",
      version = JoshutoVersion
