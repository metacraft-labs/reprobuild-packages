## `staticcheck` from source: the Go static analyzer, one static executable.
##
## Staticcheck (github.com/dominikh/go-tools, Go module `honnef.co/go/tools`)
## built as a single pure-Go executable with cgo off, so it links no C
## library and runs unchanged from its store prefix on any x86-64 Linux.
##
## ## What the version pins
##
## Release 2026.2.2, which is module version v0.8.2: both tags name commit
## `54455593555daf6bfcf3c480faaada7de3145357`. The source is the GitHub tag
## archive of `2026.2.2` (the release's own name, and the URL Homebrew
## fetches). `go.mod` declares `go 1.26.0`, a minimum toolchain, so the
## recipe asks the catalog's `go` for 1.26 or newer.
##
## The version string needs no stamp: it is a constant in
## `lintcmd/version/version.go` (`Version = "2026.2.2"`,
## `MachineVersion = "0.8.2"`), so `staticcheck -version` prints
## `staticcheck 2026.2.2 (0.8.2)` from a tarball build with no VCS
## information. Upstream's own release build (`dist/build.sh`) is
## `CGO_ENABLED=0 go build -trimpath` with no `-ldflags`; `go_package` does
## the same.
##
## ## Digest
##
## The GitHub tag archive answered 403 from the cloud sandbox this recipe
## was written in, so its SHA-256 was not taken from downloaded bytes. It
## was computed over `git archive --format=tar --prefix=go-tools-2026.2.2/
## 2026.2.2 | gzip -n`, a reproduction of GitHub's tag archive checked
## byte-for-byte against `packages/source/shfmt`'s recorded digest, and it
## equals the digest Homebrew publishes for this same URL
## (`Formula/s/staticcheck.rb`). Upstream publishes no source checksum.
##
## ## Prior art, and where this recipe differs
##
## nixpkgs (`pkgs/by-name/go/go-tools/package.nix`) builds every command of
## the module (`excludedPackages = [ "website" ]`), so it also installs the
## `structlayout` tools; it sets no ldflags, tags or options. This recipe
## builds `./cmd/staticcheck` alone, because the identity it realizes is
## `staticcheck`. Spack has no package for it.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## ## Verification
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` of this directory
## with the host's tools (`--tool-provisioning=path`) and the catalog's go.dev
## Go 1.26.10 archive (`--tool-provisioning-for go=tarball`). The executable is
## static, built with `CGO_ENABLED=0` and `-trimpath`; `staticcheck -version`
## printed `staticcheck 2026.2.2 (0.8.2)`, and `staticcheck ./...` on a one-file
## sample module exited 0.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  StaticcheckVersion* = "2026.2.2"
  StaticcheckModuleVersion* = "0.8.2"
  StaticcheckCommit* = "54455593555daf6bfcf3c480faaada7de3145357"
  StaticcheckSourceSha256* =
    "f957eca5ee25bba46711433bfc320e0e900304ebb89641264bde256031926139"
  StaticcheckMainPackage* = "./cmd/staticcheck"

package staticcheckSource:
  versions:
    "2026.2.2":
      sourceRevision = StaticcheckVersion
      sourceUrl = "https://github.com/dominikh/go-tools/archive/refs/tags/" &
        StaticcheckVersion & ".tar.gz"
      sourceRepository = "https://github.com/dominikh/go-tools.git"

  fetch:
    url: "https://github.com/dominikh/go-tools/archive/refs/tags/2026.2.2.tar.gz"
    sha256: "f957eca5ee25bba46711433bfc320e0e900304ebb89641264bde256031926139"
    # A GitHub tag archive wraps its tree in one `<repo>-<tag>` directory,
    # so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum toolchain, not a preference. The
    # whole toolchain this package needs: cgo is off.
    "go >=1.26"

  config:
    discard

  executable staticcheck:
    discard

  build:
    setCurrentOwningPackageOverride("staticcheckSource")
    try:
      let pkg = go_package(
        binaryName = "staticcheck",
        mainPackage = StaticcheckMainPackage,
        cgo = false)
      discard pkg.executable("staticcheck")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
