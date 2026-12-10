## The `opentofu` from-source recipe: the pins a version bump has to move
## together, read back.
##
## The tag archive's URL and digest, the version stamped through `-ldflags`
## and the version `packages/interfaces/opentofu` fetches as a binary are
## separate literals; a bump that edited one and not the others would still
## compile. Each is checked below.

import std/[os, strutils, unittest]

import repro_project_dsl
import ./repro

suite "opentofu source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("opentofuSource")
    check spec.url ==
      "https://github.com/opentofu/opentofu/archive/refs/tags/v1.12.12.tar.gz"
    check spec.hashHex ==
      "4d7ab3975e8dc4c3b351d3280fe65e9c904686bcfbb76f91cd6301761845e808"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("opentofuSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "opentofuSource"
    check artifacts[0].artifactName == "tofu"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    # `go.mod` declares `go 1.26.10`, a minimum toolchain. `cgo` is off, so no C compiler is involved; a competing
    # driver here would make the from-source-go convention decline it.
    # The list also carries the tools the fetch step runs (curl, tar,
    # sha256sum, ...), which the constructor adds.
    let deps = registeredNativeBuildDeps("opentofuSource")
    check "go >=1.26.10" in deps
    for dep in deps:
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)

  test "stamps the release the way upstream's build does":
    # without `dev=no` `tofu version` reports `v1.12.12-dev`; `officialBuild` is left unset, as upstream asks of third-party builds.
    check OpentofuLdflags.contains("-X github.com/opentofu/opentofu/version.dev=no")
    check not OpentofuLdflags.contains("officialBuild")

  test "realizes the same version the binary package fetches":
    # An alternative realization of one package, not a second package.
    let iface = readFile(currentSourcePath().parentDir /
      ".." / ".." / "interfaces" / "opentofu" / "repro.nim")
    check iface.contains("Version = \"" & OpentofuVersion & "\"")
    check registeredFetchSpec("opentofuSource").url.contains("v" & OpentofuVersion)
