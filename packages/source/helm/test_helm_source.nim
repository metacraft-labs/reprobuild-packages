## The `helm` from-source recipe: the pins a version bump has to move
## together, read back.
##
## The tag archive's URL and digest, the version stamped through `-ldflags`,
## and the version and command `packages/interfaces/helm` publishes are
## separate literals. A bump that edited one and not the others would still
## compile, so each is checked below.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/helm/repro as helmInterface

proc interfaceCommands(): seq[string] =
  ## Every command the canonical `helm` interface publishes, across its
  ## provisioning slices: the `executablePath` basename, as a consumer
  ## resolves it (`tests/test_tier_realizations_agree.nim` reads it the same
  ## way).
  let hits = registeredPackages().filterIt(it.packageName == "helm")
  doAssert hits.len == 1
  for slice in hits[0].tarballProvisioning:
    if slice.executablePath.len > 0:
      result.add(slice.executablePath.extractFilename.changeFileExt(""))
  for slice in hits[0].nixProvisioning:
    if slice.executablePath.len > 0:
      result.add(slice.executablePath.extractFilename.changeFileExt(""))
  result = result.deduplicate()
  result.sort()

suite "helm source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("helmSource")
    check spec.url ==
      "https://github.com/helm/helm/archive/refs/tags/v4.3.3.tar.gz"
    # The constant the header documents is the digest the fetch checks.
    check spec.hashHex == HelmSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("helmSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "helmSource"
    check artifacts[0].artifactName == "helm"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    # `go.mod` declares `go 1.26.0`, a minimum toolchain.
    # `cgo` is off, so no C compiler is involved; a competing driver here
    # would make the from-source-go convention decline the recipe. The list
    # also carries the tools the fetch step runs (curl, tar, sha256sum, ...),
    # which the constructor adds.
    let deps = registeredNativeBuildDeps("helmSource")
    check "go >=1.26" in deps
    for dep in deps:
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)

  test "stamps the release the way upstream's build does":
    # Without the stamps `helm version` reports `v4.3` and no commit.
    # Upstream's Makefile sets them; a tag archive carries no git metadata.
    check HelmLdflags.contains("-X helm.sh/helm/v4/internal/version.version=v4.3.3")
    check HelmLdflags.contains("-X helm.sh/helm/v4/internal/version.gitCommit=" & HelmCommit)
    check HelmLdflags.contains("-X helm.sh/helm/v4/internal/version.gitTreeState=clean")

  test "realizes the same package the binary interface fetches":
    # An alternative realization of one package, not a second package: the
    # same version, and the same command on PATH.
    let iface = readFile(currentSourcePath().parentDir /
      ".." / ".." / "interfaces" / "helm" / "repro.nim")
    check iface.contains("Version = \"" & HelmVersion & "\"")
    check registeredFetchSpec("helmSource").url.contains("v" & HelmVersion)
    check interfaceCommands() == @["helm"]
    check interfaceCommands() ==
      registeredArtifacts("helmSource").mapIt(it.artifactName)
