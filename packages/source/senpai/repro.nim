## `senpai` from source: the IRC client, through the `from-source-go`
## shape.
##
## ## What the version pins
##
## 0.5.0, upstream's newest release (2026-06-02), the tag `v0.5.0` on
## sourcehut. The Go module proxy serves the same tag at the same commit
## (7c800558a1804b2cc22145e3550c23452ca1c3ac), and nixpkgs master builds it
## too; the catalog's pinned nixpkgs still carries 0.4.1.
##
## ## Where the digest comes from
##
## Upstream publishes no checksum for the archive, and git.sr.ht answered
## the sandbox this recipe was written in with HTTP 502 for the whole
## session. The SHA-256 is computed over the archive as Alpine's distfiles
## mirror (`distfiles.alpinelinux.org/distfiles/edge/senpai-0.5.0.tar.gz`)
## serves it, downloaded on 2026-12-10; the same bytes match the SHA-512
## Alpine's `community/senpai` APKBUILD records for
## `git.sr.ht/~delthas/senpai/archive/v0.5.0.tar.gz`. Sourcehut generates
## these archives on request, so a build that downloads from git.sr.ht is
## the check still owed. Built in the cloud sandbox (V2) from those bytes.
##
## ## The build
##
## As upstream's Makefile and nixpkgs build it: the command at
## `./cmd/senpai`, with the release stamped into
## `git.sr.ht/~delthas/senpai.version` (`senpai -version` prints it; without
## the stamp it reports an unknown version, because a build from an archive
## carries no module version either).
##
## cgo is off, the Go shape's default. One dependency notices:
## `github.com/delthas/go-localeinfo` reads the locale's date and time
## formats through `nl_langinfo` when cgo is on and falls back to its
## built-in defaults when it is off, which is what this build gets. nixpkgs
## builds with cgo, so its senpai follows the locale there. Everything else
## in the closure is pure Go, and the result is a static executable.
##
## The manual pages (`senpai.1`, `senpai.5`) need `scdoc`, and the desktop
## entry and icons are plain files; the Go shape installs the executable
## only, so none of them is installed here, where nixpkgs installs all of
## them. Neither nixpkgs nor Spack (which has no senpai package) exposes a
## build option, so the recipe has none.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SenpaiVersion* = "0.5.0"
  SenpaiSourceUrl* = "https://git.sr.ht/~delthas/senpai/archive/v" &
    SenpaiVersion & ".tar.gz"
  SenpaiSourceSha256* =
    "1793259dca5321f1365cae9d24316d5d4cd01df648d895eaa03eacb49f433db8"
  SenpaiLdflags* = "-X git.sr.ht/~delthas/senpai.version=" & SenpaiVersion

package senpaiSource:
  versions:
    "0.5.0":
      sourceRevision = "v" & SenpaiVersion
      sourceUrl = SenpaiSourceUrl
      sourceRepository = "https://git.sr.ht/~delthas/senpai"

  fetch:
    url: "https://git.sr.ht/~delthas/senpai/archive/v0.5.0.tar.gz"
    sha256: "1793259dca5321f1365cae9d24316d5d4cd01df648d895eaa03eacb49f433db8"
    # Sourcehut wraps the tree in one `senpai-v0.5.0/` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.23"

  config:
    discard

  executable senpai:
    discard

  build:
    setCurrentOwningPackageOverride("senpaiSource")
    try:
      let pkg = go_package(
        binaryName = "senpai",
        # The module root is the library; the command lives under `cmd/`.
        mainPackage = "./cmd/senpai",
        ldflags = SenpaiLdflags,
      )
      discard pkg.executable("senpai")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
