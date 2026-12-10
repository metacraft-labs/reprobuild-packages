## kibi -- a small terminal text editor in Rust, kept to at most 1024 lines
## of code, with syntax highlighting, search and UTF-8 support.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is realized
## from source by `packages/source/kibi`, and on Linux x86_64 from upstream's
## release archive below. nixpkgs packages it as `kibi`.
##
## ## Realizations
##
## Upstream's 0.3.3 release (https://github.com/ilai-deutel/kibi/releases/tag/v0.3.3)
## publishes `kibi-v0.3.3-<target>.tar.gz` for each Rust target it builds.
## The slice pins the `x86_64-unknown-linux-musl` build, which is statically
## linked and so runs on any Linux x86_64 userland (the `-gnu` build needs
## glibc). The archive holds `kibi`, the `syntax.d/` highlighting
## definitions, a desktop entry, an icon and the licences under
## `kibi-v0.3.3-x86_64-unknown-linux-musl/`, which `stripComponents = 1`
## removes. Upstream compresses the executable with UPX.
##
## Upstream publishes no checksums for the archives. The SHA-256 below was
## computed over the archive downloaded from the GitHub release on
## 2026-12-10.

import repro_project_dsl

const
  KibiVersion = "0.3.3"
  KibiLinuxX8664MuslSha256 =
    "04e8c9c1deb404316a311929e8a32d5a9a531800f3a95a8cc0bfeccf33946212"

package kibi:
  provisioning:
    tarball url = "https://github.com/ilai-deutel/kibi/releases/download/v" &
        KibiVersion & "/kibi-v" & KibiVersion &
        "-x86_64-unknown-linux-musl.tar.gz",
      sha256 = KibiLinuxX8664MuslSha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "kibi",
      packageId = "kibi@" & KibiVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:kibi@" & KibiVersion & ":linux-x86_64:sha256:" &
        KibiLinuxX8664MuslSha256,
      version = KibiVersion
