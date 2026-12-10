## The `helm` from-source recipe: the pins a version bump has to move
## together, read back.
##
## The tag archive's URL and digest, the version stamped through `-ldflags`
## and the version `packages/interfaces/helm` fetches as a binary are
## separate literals; a bump that edited one and not the others would still
## compile. Each is checked below.

import std/[os, strutils, unittest]

import repro_project_dsl
import ./repro

suite "helm source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("helmSource")
    check spec.url ==
      "https://github.com/helm/helm/archive/refs/tags/v4.3.3.tar.gz"
    check spec.hashHex ==
      "f955a81b2716ae85bd373e324893952b087bcd0cdaa08a39fde10161eb528189"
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
    # `go.mod` declares `go 1.26.0`, a minimum toolchain. `cgo` is off, so no C compiler is involved; a competing
    # driver here would make the from-source-go convention decline it.
    # The list also carries the tools the fetch step runs (curl, tar,
    # sha256sum, ...), which the constructor adds.
    let deps = registeredNativeBuildDeps("helmSource")
    check "go >=1.26" in deps
    for dep in deps:
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)

  test "stamps the release the way upstream's build does":
    # `helm version` reports `v4.3` and no commit without the stamps; upstream's Makefile sets them, a tag archive cannot.
    check HelmLdflags.contains("-X helm.sh/helm/v4/internal/version.version=v4.3.3")
    check HelmLdflags.contains("-X helm.sh/helm/v4/internal/version.gitCommit=" & HelmCommit)
    check HelmLdflags.contains("-X helm.sh/helm/v4/internal/version.gitTreeState=clean")

  test "realizes the same version the binary package fetches":
    # An alternative realization of one package, not a second package.
    let iface = readFile(currentSourcePath().parentDir /
      ".." / ".." / "interfaces" / "helm" / "repro.nim")
    check iface.contains("Version = \"" & HelmVersion & "\"")
    check registeredFetchSpec("helmSource").url.contains("v" & HelmVersion)
