## The `kind` from-source recipe: the pins a version bump has to move
## together, read back.
##
## The tag archive's URL and digest, the version stamped through `-ldflags`
## and the version `packages/interfaces/kind` fetches as a binary are
## separate literals; a bump that edited one and not the others would still
## compile. Each is checked below.

import std/[os, strutils, unittest]

import repro_project_dsl
import ./repro

suite "kind source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("kindSource")
    check spec.url ==
      "https://github.com/kubernetes-sigs/kind/archive/refs/tags/v0.33.0.tar.gz"
    check spec.hashHex ==
      "8b00b127eb567f30b028cb032d236d990404e9fd83ce7798db7f9c7a305fab34"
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
    # `go.mod` declares `go 1.17`; the catalog's current Go builds it. `cgo` is off, so no C compiler is involved; a competing
    # driver here would make the from-source-go convention decline it.
    # The list also carries the tools the fetch step runs (curl, tar,
    # sha256sum, ...), which the constructor adds.
    let deps = registeredNativeBuildDeps("kindSource")
    check "go >=1.23" in deps
    for dep in deps:
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)

  test "stamps the release the way upstream's build does":
    # upstream's Makefile stamps the commit; the version itself is a constant in the source.
    check KindLdflags.contains("-X sigs.k8s.io/kind/pkg/cmd/kind/version.gitCommit=" & KindCommit)

  test "realizes the same version the binary package fetches":
    # An alternative realization of one package, not a second package.
    let iface = readFile(currentSourcePath().parentDir /
      ".." / ".." / "interfaces" / "kind" / "repro.nim")
    check iface.contains("Version = \"" & KindVersion & "\"")
    check registeredFetchSpec("kindSource").url.contains("v" & KindVersion)
