## `natscli` from source: the `nats` command-line client.
##
## `nats` publishes, subscribes, makes requests, manages JetStream streams
## and key-value buckets and benchmarks a NATS server; it is the client a
## developer runs against the `nats-server` this catalog also builds. One Go
## module, `github.com/nats-io/natscli`, with the command at `./nats`.
##
## ## What the version pins
##
## 0.5.2, upstream's latest stable release, the same version the
## `packages/interfaces/natscli` release-archive arm fetches. The module
## declares `go 1.26.0`.
##
## ## Provenance
##
## * Source digest: the SHA-256 of GitHub's tag archive, computed over a
##   byte-identical reproduction of it (`git archive` of tag `v0.5.2`,
##   commit 9220732d8cab, through `gzip -n`); it equals the digest Homebrew
##   records for the same archive URL (its `nats` formula), and the
##   unpacked tree equals the source hash Nixpkgs pins.
## * Build: built in the cloud sandbox (V2), 2026-12-10: a path-mode
##   `repro build` with Go 1.26.11, then `nats --version` and one message
##   published and received through the `nats-server` recipe's build.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/na/natscli`) builds `subPackages = [ "nats" ]`
## with `-s -w -X main.version=<version>`; upstream's goreleaser stamps the
## same variable with the bare version, and Homebrew with a leading `v`.
## The recipe follows upstream and Nixpkgs, so `nats --version` prints
## `0.5.2`; without the stamp it would print Go's `(devel)` for a build
## from a tag archive. `-s -w` is left out: the other Go recipes here keep
## symbols, and stripping is a packaging choice rather than a build one.
## Spack has no package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NatscliVersion* = "0.5.2"
  NatscliSourceUrl* =
    "https://github.com/nats-io/natscli/archive/refs/tags/v" &
      NatscliVersion & ".tar.gz"
  NatscliSourceSha256* =
    "6a735b879a19a7abaa4b45e512f23ddb7df6e8f1cd14b32091cd8568e4e94f63"
  NatscliLdflags* = "-X main.version=" & NatscliVersion

package natscliSource:
  versions:
    "0.5.2":
      sourceRevision = "v" & NatscliVersion
      sourceUrl = NatscliSourceUrl
      sourceRepository = "https://github.com/nats-io/natscli.git"

  fetch:
    url: NatscliSourceUrl
    sha256: NatscliSourceSha256
    # The tag archive wraps its tree in `natscli-<version>/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` declares `go 1.26.0`; cgo is off.
    "go >=1.26"

  config:
    discard

  executable nats:
    discard

  build:
    setCurrentOwningPackageOverride("natscliSource")
    try:
      let pkg = go_package(
        binaryName = "nats",
        # The module root holds libraries; the command is `./nats`.
        mainPackage = "./nats",
        ldflags = NatscliLdflags,
      )
      discard pkg.executable("nats")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
