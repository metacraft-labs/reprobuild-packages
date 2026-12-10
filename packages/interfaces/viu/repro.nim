## viu -- viu, a terminal image viewer (atanunq/viu).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Besides the
## release archive below, `packages/source/viu` builds the same version
## from its crate.
##
## The release asset is upstream's own for 1.6.1, as its `rust.yml`
## workflow names it: `viu-x86_64-unknown-linux-musl`, a bare static
## executable with no archive around it, so the slice is
## `archiveType = "raw"` and realize renames the download to `viu`. Only
## the Linux x86_64 asset is pinned here.
##
## The SHA-256 below was computed over the asset downloaded on 2026-12-10;
## upstream publishes no checksum file of its own. The file was inspected,
## not run: a static-pie x86-64 ELF executable.

import repro_project_dsl

const
  ViuVersion = "1.6.1"
  ViuBase = "https://github.com/atanunq/viu/releases/download/v" &
    ViuVersion & "/viu-"

package viu:
  provisioning:
    tarball url = ViuBase & "x86_64-unknown-linux-musl",
      sha256 = "f108265ff0441406290d5f53f64a2b88d4db530a7389a5dcd771bf782aa3ec6e",
      archiveType = "raw",
      executablePath = "viu",
      packageId = "viu@" & ViuVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:viu@" & ViuVersion &
        ":linux-x86_64:sha256:f108265ff0441406290d5f53f64a2b88d4db530a7389a5dcd771bf782aa3ec6e",
      version = ViuVersion
