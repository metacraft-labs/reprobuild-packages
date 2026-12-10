## jql -- jql, the JSON query language command-line tool
## (yamafaktory/jql).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe under `packages/source/jql` builds it from the crates.io release,
## and the nixpkgs attribute of the same name is `jql`.
##
## The Linux x86_64 archive is upstream's own for 9.0.6, as its
## `release.yml` names it: `jql-v9.0.6-x86_64-unknown-linux-musl.tar.gz`, a
## static musl build holding `jql` at the archive's root, so nothing is
## stripped. The SHA-256 below is the one in upstream's
## `jql-v9.0.6-x86_64-unknown-linux-musl.tar.gz.sha256` for the release, and
## the bytes downloaded from the URL match it (2026-12-10). That binary was
## run and reports `jql 9.0.6`. Only the Linux x86_64 arm is pinned here.

import repro_project_dsl

const
  JqlArchiveVersion = "9.0.6"
  JqlReleaseBase = "https://github.com/yamafaktory/jql/releases/download/jql-v" &
    JqlArchiveVersion & "/jql-v" & JqlArchiveVersion & "-"

package jql:
  provisioning:
    tarball url = JqlReleaseBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "1db7b9411afaade0a3233f13779ad547e2336639913af9092a84a2c67691beb1",
      archiveType = "tar.gz",
      executablePath = "jql",
      packageId = "jql@" & JqlArchiveVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:jql@" & JqlArchiveVersion &
        ":linux-x86_64:sha256:1db7b9411afaade0a3233f13779ad547e2336639913af9092a84a2c67691beb1"
