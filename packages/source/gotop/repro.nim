## gotop built from its upstream release tag.
##
## gotop is a terminal activity monitor drawn with Unicode graphs: CPU,
## memory, disk, network, temperature and battery widgets plus a sortable
## process list. This is the maintained `xxxserxxx/gotop` fork; the original
## `cjbassi/gotop` is archived.
##
## ## Source and digest
##
## v4.2.0 (tag commit `f590a568`, 2022-09-29) is the latest release. The
## upstream default branch is 30 commits ahead of it, but none of those
## commits is tagged. The fetch pins GitHub's archive of the tag. Upstream
## publishes no checksum for it, and GitHub's archive endpoint refused
## requests (HTTP 403) from the sandbox this recipe was written in. The
## SHA-256 below was therefore computed over a copy of the same archive
## downloaded on 2026-12-10 from Alpine's distfile mirror
## (`distfiles.alpinelinux.org/distfiles/edge/gotop-4.2.0.tar.gz`,
## 1,204,736 bytes). Alpine's published SHA-512 for that file matches the
## copy, Homebrew and the Arch User Repository pin the same SHA-256 for
## the GitHub URL, and
## `git archive --prefix=gotop-4.2.0/ v4.2.0 | gzip -cn` regenerates the
## same bytes.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` on x86_64
## Linux with Go 1.24. GitHub answered the archive URL with HTTP 403 there,
## so the build read the same bytes, checked against the digest above, from
## its fetch cache. The program is statically linked, and `gotop --version`
## printed `gotop v4.2.0 (Hadean)`.
##
## ## Build
##
## `go_package` over `./cmd/gotop`, the module's only main package, with cgo
## off. No package on the Linux build path uses cgo; upstream's release
## binaries are built with `CGO_ENABLED=0` too. The `-X main.Version` flag
## stamps the release into `gotop --version`, which otherwise prints
## `0.0.0`. `-s -w` drops the symbol table and DWARF data, as upstream's
## release builds and Nixpkgs do. `main.BuildDate` is left at its built-in
## value, as Nixpkgs leaves it, so `gotop --version` prints
## `gotop v4.2.0 (Hadean)` and the output does not depend on the build time.
##
## `go.mod` declares `go 1.16`, so the module graph is not pruned:
## `go mod download all` fetches 62 modules, and it checks the 15 modules
## missing from the tarball's `go.sum` against the Go checksum database.
## None of those 15 is compiled into the program.
##
## Nixpkgs also generates a manual page by running the new binary with
## `--create-manpage`. That page's `.TH` line carries the date of the run,
## so this recipe installs no manual page.
##
## The process widget lists processes with `ps -axo pid:10,comm:50,...`,
## a procps-ng option syntax, and sends signals with `kill` and `pkill`.
## Those commands come from the host. Nixpkgs declares no dependency for
## them either, and no catalog identity names them as commands, so a
## `procps` runtime dependency could not be realized from `PATH`.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/go/gotop/package.nix` (nixos-unstable `f13cc226`):
## 4.2.0 from the same tag, `buildGoModule` with
## `-s -w -X main.Version=v4.2.0`, no patches and no options, plus the
## generated manual page. Spack has no gotop package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GotopVersion* = "4.2.0"
  GotopSourceUrl* =
    "https://github.com/xxxserxxx/gotop/archive/refs/tags/v" & GotopVersion &
      ".tar.gz"
  GotopSourceHash* =
    "e9d9041903acb6bd3ffe94e0a02e69eea53f1128274da1bfe00fe44331ccceb1"
  GotopSourceRepository* = "https://github.com/xxxserxxx/gotop.git"
  GotopMainPackage* = "./cmd/gotop"
  GotopLdflags* = "-s -w -X main.Version=v" & GotopVersion

package gotopSource:
  versions:
    "4.2.0":
      sourceRevision = "v" & GotopVersion
      sourceUrl = GotopSourceUrl
      sourceRepository = GotopSourceRepository

  fetch:
    url: GotopSourceUrl
    sha256: GotopSourceHash
    # A GitHub tag archive wraps its tree in one `gotop-4.2.0` directory,
    # so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.23"

  config:
    discard

  executable gotop:
    discard

  build:
    setCurrentOwningPackageOverride("gotopSource")
    try:
      let pkg = go_package(
        binaryName = "gotop",
        mainPackage = GotopMainPackage,
        ldflags = GotopLdflags,
      )
      discard pkg.executable("gotop")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # None declared: the process widget's `ps`, `kill` and `pkill` are the
    # host's (see the header).
    discard
