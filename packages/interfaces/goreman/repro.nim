## goreman -- goreman (mattn/goreman), a Go clone of foreman: it starts the
## processes a `Procfile` lists and multiplexes their output.
##
## Each Procfile entry runs through `/bin/sh -c`, a path the program
## hard-codes.
##
## ## Realizations
##
## Upstream's release archive for 0.3.19
## (https://github.com/mattn/goreman/releases/tag/v0.3.19) for Linux x86_64,
## `goreman_v0.3.19_linux_amd64.tar.gz`. Its files are under
## `goreman_v0.3.19_linux_amd64/`, which `stripComponents = 1` removes,
## leaving `goreman`, `LICENSE` and `README.md`. Only Linux x86_64 is
## pinned; upstream also builds a Linux arm64 archive and macOS and Windows
## zips.
##
## Upstream's Linux executable is built with cgo and is dynamically linked
## against glibc (`/lib64/ld-linux-x86-64.so.2`), so this arm runs only on a
## host that provides that loader. `packages/source/goreman` builds the same version
## with cgo off, as a static executable.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## Upstream publishes no checksums for its release assets. The SHA-256 below
## was computed over the archive downloaded from the release (2026-12-10);
## the MD5 the download server reported for the file matched those bytes.

import repro_project_dsl

const
  GoremanVersion = "0.3.19"
  GoremanBase = "https://github.com/mattn/goreman/releases/download/v" &
    GoremanVersion & "/goreman_v" & GoremanVersion & "_"

package goreman:
  provisioning:
    tarball url = GoremanBase & "linux_amd64.tar.gz",
      sha256 = "3a295da503fc2113620c723f2be26f1322818f53575cf85c31a605d76e97f585",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "goreman",
      packageId = "goreman@" & GoremanVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:goreman@" & GoremanVersion &
        ":linux-x86_64:sha256:3a295da503fc2113620c723f2be26f1322818f53575cf85c31a605d76e97f585",
      version = GoremanVersion
