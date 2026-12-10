## The `kind` from-source recipe: the pins a version bump has to move
## together, read back.
##
## The tag archive's URL and digest, the version stamped through `-ldflags`,
## and the version and command `packages/interfaces/kind` publishes are
## separate literals. A bump that edited one and not the others would still
## compile, so each is checked below.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/kind/repro as kindInterface

proc interfaceCommands(): seq[string] =
  ## Every command the canonical `kind` interface publishes, across its
  ## provisioning slices: the `executablePath` basename, as a consumer
  ## resolves it (`tests/test_tier_realizations_agree.nim` reads it the same
  ## way).
  let hits = registeredPackages().filterIt(it.packageName == "kind")
  doAssert hits.len == 1
  for slice in hits[0].tarballProvisioning:
    if slice.executablePath.len > 0:
      result.add(slice.executablePath.extractFilename.changeFileExt(""))
  for slice in hits[0].nixProvisioning:
    if slice.executablePath.len > 0:
      result.add(slice.executablePath.extractFilename.changeFileExt(""))
  result = result.deduplicate()
  result.sort()

suite "kind source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("kindSource")
    check spec.url ==
      "https://github.com/kubernetes-sigs/kind/archive/refs/tags/v0.33.0.tar.gz"
    # The constant the header documents is the digest the fetch checks.
    check spec.hashHex == KindSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("kindSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "kindSource"
    check artifacts[0].artifactName == "kind"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    # `go.mod` says `go 1.17`, but upstream builds the release with Go
    # 1.26 (its `.go-version`); an older Go would ship an unsupported
    # `net/http` and `crypto/tls`.
    # `cgo` is off, so no C compiler is involved; a competing driver here
    # would make the from-source-go convention decline the recipe. The list
    # also carries the tools the fetch step runs (curl, tar, sha256sum, ...),
    # which the constructor adds.
    let deps = registeredNativeBuildDeps("kindSource")
    check "go >=1.26" in deps
    for dep in deps:
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)

  test "stamps the release the way upstream's build does":
    # Upstream's Makefile stamps the commit; the version itself is a
    # constant in the source.
    check KindLdflags.contains("-X sigs.k8s.io/kind/pkg/cmd/kind/version.gitCommit=" & KindCommit)

  test "realizes the same package the binary interface fetches":
    # An alternative realization of one package, not a second package: the
    # same version, and the same command on PATH.
    let iface = readFile(currentSourcePath().parentDir /
      ".." / ".." / "interfaces" / "kind" / "repro.nim")
    check iface.contains("Version = \"" & KindVersion & "\"")
    check registeredFetchSpec("kindSource").url.contains("v" & KindVersion)
    check interfaceCommands() == @["kind"]
    check interfaceCommands() ==
      registeredArtifacts("kindSource").mapIt(it.artifactName)
