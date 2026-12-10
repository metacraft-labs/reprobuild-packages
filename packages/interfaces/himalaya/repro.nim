## himalaya -- the Pimalaya command-line mail client (pimalaya/himalaya).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## The Linux x86_64 realization is upstream's own release asset for 3.0.0,
## `himalaya.x86_64-linux.tgz`: a static executable `himalaya` at the
## archive's root, beside `share/` (completions, manual pages, JSON
## schemas), so nothing is stripped. Its SHA-256 was computed over the
## downloaded asset (2026-12-10); upstream publishes no checksum file.
## `packages/source/himalaya` builds the same version from source. nixpkgs
## carries it as the attribute `himalaya`.

import repro_project_dsl

const
  HimalayaVersion = "3.0.0"
  HimalayaBase = "https://github.com/pimalaya/himalaya/releases/download/v" &
    HimalayaVersion & "/himalaya."

package himalaya:
  provisioning:
    tarball url = HimalayaBase & "x86_64-linux.tgz",
      sha256 = "508514408465f03578b36d2c57e7ad5bbcfd023193931d7524a3a36664a2128b",
      archiveType = "tar.gz",
      executablePath = "himalaya",
      packageId = "himalaya@" & HimalayaVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:himalaya@" & HimalayaVersion &
        ":linux-x86_64:sha256:508514408465f03578b36d2c57e7ad5bbcfd023193931d7524a3a36664a2128b",
      version = HimalayaVersion
