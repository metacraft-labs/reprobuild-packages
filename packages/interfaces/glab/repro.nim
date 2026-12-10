## glab -- the GitLab command-line client (gitlab.com/gitlab-org/cli):
## merge requests, issues, pipelines and releases of a GitLab instance from
## the terminal.
##
## ## Realizations
##
## * Nix: `nixpkgs#glab` at the canonical nixpkgs revision, which carries
##   1.74.0 -- an older release than the archive arms below. A `uses:` that
##   names a range above 1.74 selects an archive arm.
## * Release archives for 1.138.0, from the GitLab release's asset links
##   (`/-/releases/v1.138.0/downloads/...`, which redirect to the project's
##   generic package registry). Each `glab_1.138.0_linux_<arch>.tar.gz` holds
##   `bin/glab` beside `LICENSE`, `README.md` and `CHANGELOG.md` with no
##   wrapping directory, so nothing is stripped. The binaries are static Go
##   programs. Only Linux x86_64 and aarch64 are pinned here.
## * No source recipe yet: 1.138.0's `go.mod` needs Go 1.27, newer than any
##   Go the catalog provides, so a from-source realization waits for one.
##
## Every archive arm declares its `version`, because the engine offers an arm
## without one to unranged uses only. The Nix arm has none, like every
## `nixPackage` arm in this catalog: it realizes whatever the pinned nixpkgs
## carries.
##
## Each SHA-256 below is upstream's published checksum for the archive (the
## release's `checksums.txt`), and matches the digest computed over the
## downloaded archive (2026-12-10). The x86_64 binary was run once and
## reported `glab 1.138.0 (5babdc6de)`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GlabVersion = "1.138.0"
  GlabBase = "https://gitlab.com/gitlab-org/cli/-/releases/v" & GlabVersion &
    "/downloads/glab_" & GlabVersion & "_"

package glab:
  provisioning:
    nixPackage "nixpkgs#glab", executablePath = "bin/glab",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GlabBase & "linux_amd64.tar.gz",
      sha256 = "e05114f037d4d93a80003c410473c271421808c2939163d490fc30d4107d9971",
      archiveType = "tar.gz",
      executablePath = "bin/glab",
      packageId = "glab@" & GlabVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:glab@" & GlabVersion &
        ":linux-x86_64:sha256:e05114f037d4d93a80003c410473c271421808c2939163d490fc30d4107d9971",
      version = GlabVersion

    tarball url = GlabBase & "linux_arm64.tar.gz",
      sha256 = "568c4b073c3d5c3740e03652e54fdd879424108571c5d4b91313ad1ca2143f93",
      archiveType = "tar.gz",
      executablePath = "bin/glab",
      packageId = "glab@" & GlabVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:glab@" & GlabVersion &
        ":linux-aarch64:sha256:568c4b073c3d5c3740e03652e54fdd879424108571c5d4b91313ad1ca2143f93",
      version = GlabVersion
