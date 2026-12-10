## fastfetch -- fastfetch, the system information tool (the maintained
## successor of neofetch).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The recipe at
## `packages/source/fastfetch` builds it from source.
##
## Upstream publishes a Linux x86_64 binary archive with every release, so
## this definition also realizes it from that archive: 2.72.0's
## `fastfetch-linux-amd64.tar.gz`, which holds
## `fastfetch-linux-amd64/usr/bin/fastfetch` beside `flashfetch`, the man
## page, the shell completions and the presets. Its SHA-256 is the one
## upstream publishes in the release's `sha256sums.txt`; a download of the
## asset (2026-12-10) hashed to the same value.

import repro_project_dsl

const
  FastfetchVersion = "2.72.0"
  FastfetchBase = "https://github.com/fastfetch-cli/fastfetch/releases/download/" &
    FastfetchVersion & "/fastfetch-"

package fastfetch:
  provisioning:
    tarball url = FastfetchBase & "linux-amd64.tar.gz",
      sha256 = "bb18afe171c65e12fed88ee0f5e5b26031412d6b9c21d6d65d6ebee15ef8e083",
      archiveType = "tar.gz",
      executablePath = "fastfetch-linux-amd64/usr/bin/fastfetch",
      packageId = "fastfetch@" & FastfetchVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:fastfetch@" & FastfetchVersion &
        ":linux-x86_64:sha256:bb18afe171c65e12fed88ee0f5e5b26031412d6b9c21d6d65d6ebee15ef8e083"
