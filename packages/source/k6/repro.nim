## `k6` from source: Grafana's load-testing tool, scripted in JavaScript.
##
## k6 runs JavaScript test scripts (`k6 run script.js`) against HTTP,
## WebSocket and gRPC services and reports latency and throughput against
## thresholds. It is one Go module whose main package is the repository
## root, so this is the plain `from-source-go` shape: one command, no cgo.
## The JavaScript runtime (sobek) is pure Go.
##
## ## What the version pins
##
## 2.4.0, upstream's latest release, the same version the
## `packages/interfaces/k6` release-archive arm fetches. `go.mod` declares
## `go 1.26.0` and no `toolchain`. The version `k6 version` prints is a
## constant in `internal/build/version.go`, so no stamp sets it.
##
## ## Provenance
##
## * Source digest: the SHA-256 of GitHub's tag archive, computed over a
##   byte-identical reproduction of it (`git archive` of tag `v2.4.0`,
##   commit dd9395906d48, through `gzip -n`). It equals the digest Homebrew,
##   MacPorts and the AUR record for the same archive; the copy on MacPorts'
##   distfile mirror (https://distfiles.macports.org/go/k6-2.4.0.tar.gz) is
##   byte-identical to the reproduction, and the unpacked tree equals the
##   source hash Nixpkgs pins.
## * Build: built on 2026-12-10 (x86_64 Linux) with `repro build
##   --tool-provisioning=path packages/source/k6`, reprobuild 053c9e1a27d2
##   and go.dev's Go 1.26.10: a static binary with SHA-256
##   e736dd13493874f2895390de933525ca5da3cd0589e56760adcf89ef0772e717.
##   Rebuilt on 2026-12-15 (x86_64 Linux) with `--tool-provisioning=nix`
##   and reprobuild 7925def1228c (0.2.38), where `go >=1.26` resolves to
##   the `go` identity's Go 1.26.10 tarball arm: the same SHA-256. `k6 version`
##   prints `k6 v2.4.0 (commit/devel, go1.26.10, linux/amd64)`: k6 reads its
##   commit only from Go's VCS build information, which a build from a tag
##   archive does not have. The build-output test checks the version and
##   runs a script.
##
## ## Prior art
##
## Upstream's release build (`build-release.sh`) is `CGO_ENABLED=0 go build
## -trimpath` with one stamp, `internal/build.BuildOrigin=release`, which
## marks the binary as an official upstream build in k6's anonymous usage
## report and nothing else. Nixpkgs (`pkgs/by-name/k6/k6/package.nix`)
## builds `subPackages = [ "./" ]` from the vendored tree with no stamp and
## no options; Spack has no k6 package. The recipe matches both in the
## build itself: no stamp, because this is not upstream's official build,
## and no build tags.
##
## One deviation from Nixpkgs: its package also generates bash, fish and
## zsh completions after the build (`k6 completion <shell>`) and installs
## them. This recipe installs only the `k6` binary: `go_package` has no
## post-build step to run the built binary, and no source recipe in the
## catalog installs completions. `k6 completion <shell>` prints them at
## run time.
##
## The tree also vendors its dependencies (`vendor/`, consistent with
## `go.mod`). `go_package` builds from the module cache instead: its
## download step fetches every module of the build list and verifies it
## against the tree's `go.sum`, and the build then runs offline. The module
## versions are the ones `vendor/modules.txt` lists, so the binary is built
## from the same dependency sources either way.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  K6Version* = "2.4.0"
  K6Commit* = "dd9395906d48437a8d7ab53e309afa47ad8d67e0"
    ## The commit tag `v2.4.0` points at, recorded for provenance: a tag
    ## archive carries no `.git`, and k6 takes no commit stamp.
  K6SourceUrl* =
    "https://github.com/grafana/k6/archive/refs/tags/v" & K6Version &
      ".tar.gz"
  K6SourceSha256* =
    "0eb3c64b3debee94d46a19ae895c10de6385b5f4b2a2c24956d49aabc1808bd1"

package k6Source:
  versions:
    "2.4.0":
      sourceRevision = "v" & K6Version
      sourceUrl = K6SourceUrl
      sourceRepository = "https://github.com/grafana/k6.git"

  fetch:
    url: K6SourceUrl
    sha256: K6SourceSha256
    # The tag archive wraps its tree in `k6-<version>/`; one component of
    # strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` declares `go 1.26.0`, a minimum toolchain since Go 1.21. cgo
    # is off, so the Go toolchain is the whole build.
    "go >=1.26"

  config:
    discard

  executable k6:
    discard

  build:
    setCurrentOwningPackageOverride("k6Source")
    try:
      let pkg = go_package(
        binaryName = "k6",
        # `main.go` at the module root calls `cmd.Execute()`.
        mainPackage = ".",
      )
      discard pkg.executable("k6")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
