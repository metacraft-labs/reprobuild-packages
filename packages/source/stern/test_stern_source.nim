## The `stern` from-source recipe: the pins a version bump has to move
## together, read back.
##
## The tag archive's URL and digest, the version stamped through `-ldflags`,
## and the version and command `packages/interfaces/stern` publishes are
## separate literals. A bump that edited one and not the others would still
## compile, so each is checked below.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/stern/repro as sternInterface

proc interfaceCommands(): seq[string] =
  ## Every command the canonical `stern` interface publishes, across its
  ## provisioning slices: the `executablePath` basename, as a consumer
  ## resolves it (`tests/test_tier_realizations_agree.nim` reads it the same
  ## way).
  let hits = registeredPackages().filterIt(it.packageName == "stern")
  doAssert hits.len == 1
  for slice in hits[0].tarballProvisioning:
    if slice.executablePath.len > 0:
      result.add(slice.executablePath.extractFilename.changeFileExt(""))
  for slice in hits[0].nixProvisioning:
    if slice.executablePath.len > 0:
      result.add(slice.executablePath.extractFilename.changeFileExt(""))
  result = result.deduplicate()
  result.sort()

suite "stern source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("sternSource")
    check spec.url ==
      "https://github.com/stern/stern/archive/refs/tags/v1.34.0.tar.gz"
    # The constant the header documents is the digest the fetch checks.
    check spec.hashHex == SternSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("sternSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "sternSource"
    check artifacts[0].artifactName == "stern"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    # `go.mod` declares `go 1.26.2`, a minimum toolchain.
    # `cgo` is off, so no C compiler is involved; a competing driver here
    # would make the from-source-go convention decline the recipe. The list
    # also carries the tools the fetch step runs (curl, tar, sha256sum, ...),
    # which the constructor adds.
    let deps = registeredNativeBuildDeps("sternSource")
    check "go >=1.26.2" in deps
    for dep in deps:
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)

  test "stamps the release the way upstream's build does":
    # Without the stamps `stern --version` prints `version: dev`. The
    # date is the commit's, so two builds agree.
    check SternLdflags.contains("-X github.com/stern/stern/cmd.version=1.34.0")
    check SternLdflags.contains("-X github.com/stern/stern/cmd.commit=" & SternCommit)
    check SternLdflags.contains("-X github.com/stern/stern/cmd.date=" & SternCommitDate)

  test "realizes the same package the binary interface fetches":
    # An alternative realization of one package, not a second package: the
    # same version, and the same command on PATH.
    let iface = readFile(currentSourcePath().parentDir /
      ".." / ".." / "interfaces" / "stern" / "repro.nim")
    check iface.contains("Version = \"" & SternVersion & "\"")
    check registeredFetchSpec("sternSource").url.contains("v" & SternVersion)
    check interfaceCommands() == @["stern"]
    check interfaceCommands() ==
      registeredArtifacts("sternSource").mapIt(it.artifactName)
