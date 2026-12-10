## chezmoi from source: manages dotfiles across machines from a source
## directory, with templates, per-machine data, secrets from password
## managers and encrypted files.
##
## * Source: upstream's source archive for 2.75.0, the latest release
##   (https://github.com/twpayne/chezmoi/releases/download/v2.75.0/chezmoi-2.75.0.tar.gz;
##   the tag names commit 2db10fbbe519c47a6dededc29389ab90549dc44f, which
##   the archive's `COMMIT` file repeats).
## * sha256: from upstream's `chezmoi_2.75.0_checksums.txt` for the release,
##   whose cosign signature verified against upstream's published
##   `chezmoi_cosign.pub`; the downloaded archive matches it.
## * Build: one pure-Go command from the module root, with the catalog's Go
##   (`go.mod` says `go 1.26.0`, a minimum). The link flags stamp the
##   version, the commit, the commit's date (so the stamp does not depend on
##   when the build runs) and `builtBy`, the four variables upstream's
##   packaging guide asks distributions to set; `-s -w` as upstream's release
##   build. The `noupgrade` tag, which the same guide asks distributions for,
##   leaves out `chezmoi upgrade`, which replaces the running binary with a
##   download from GitHub and would bypass the package.
## * cgo: off, the catalog's Go convention, as upstream builds every Linux
##   architecture but x86_64. Upstream's two x86_64 Linux archives turn it
##   on (against glibc, and statically against musl), which routes user and
##   group lookups through the C library; with cgo off, Go's own lookup reads
##   `/etc/passwd` and `/etc/group`.
## * Completions: not installed. The archive carries generated bash, fish,
##   zsh and PowerShell completions, but the Go constructor stages the
##   executable only; `chezmoi completion <shell>` prints the same scripts.
## * Prior art: Nixpkgs `pkgs/by-name/ch/chezmoi/package.nix` at
##   f13cc2263db2091fb4650f8029eb334455cbde33 (`buildGoModule`, 2.74.2; ldflags
##   `-s -w -X main.version=… -X main.builtBy=nixpkgs`, no tags, no checks,
##   bash, fish and zsh completions installed; no override flags). This
##   recipe follows it except for the `noupgrade` tag, the commit and date
##   stamps (upstream's packaging guide) and the completions (above). Spack
##   has no chezmoi package. Neither exposes a build option, so this recipe
##   declares none.
## * Tests: upstream's Go test suite is not run (Nixpkgs disables it too).
## * Verification: built in the cloud sandbox (V2), with `repro build` and
##   Go 1.26.10 provisioned from its release tarball; the build-output test
##   then checked the version stamp and the missing `upgrade` command, and
##   ran `init`, `managed`, `apply` and `verify` against a fixture source
##   directory.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ChezmoiVersion* = "2.75.0"
  ChezmoiCommit* = "2db10fbbe519c47a6dededc29389ab90549dc44f"
    ## The commit `refs/tags/v2.75.0` names.
  ChezmoiCommitDate* = "2026-12-08T23:54:57Z"
    ## That commit's committer date, in the form upstream's release stamps.
  ChezmoiSourceUrl* =
    "https://github.com/twpayne/chezmoi/releases/download/v2.75.0/chezmoi-2.75.0.tar.gz"
  ChezmoiSourceSha256* =
    "3ff7118bb99753186d2c56d30eb2dbdf23698f8c688f66bb53f57b708b2d89a2"
  ChezmoiSourceRepository* = "https://github.com/twpayne/chezmoi.git"
  ChezmoiBuiltBy* = "reprobuild"
  ChezmoiLdflags* = "-s -w -X main.version=" & ChezmoiVersion &
    " -X main.commit=" & ChezmoiCommit &
    " -X main.date=" & ChezmoiCommitDate &
    " -X main.builtBy=" & ChezmoiBuiltBy
  ChezmoiTags* = ["noupgrade"]

package chezmoiSource:
  versions:
    "2.75.0":
      sourceRevision = "v" & ChezmoiVersion
      sourceUrl = ChezmoiSourceUrl
      sourceRepository = ChezmoiSourceRepository

  fetch:
    url: "https://github.com/twpayne/chezmoi/releases/download/v2.75.0/chezmoi-2.75.0.tar.gz"
    sha256: "3ff7118bb99753186d2c56d30eb2dbdf23698f8c688f66bb53f57b708b2d89a2"
    # The archive wraps its tree in `chezmoi-2.75.0/`; the strip lands
    # `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum toolchain, not a preference.
    "go >=1.26"

  config:
    discard

  executable chezmoi:
    discard

  build:
    setCurrentOwningPackageOverride("chezmoiSource")
    try:
      let pkg = go_package(
        binaryName = "chezmoi",
        # The main package is the module root (`main.go`).
        mainPackage = ".",
        ldflags = ChezmoiLdflags,
        tags = @ChezmoiTags,
      )
      discard pkg.executable("chezmoi")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
