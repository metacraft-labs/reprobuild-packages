## The `checkmake` from-source recipe.
##
## The tarball comes from the GitHub tag of the project's current home, the
## command's package lives under `cmd/`, and the linker stamps a version that
## must name the same tag and a build time that must not move between builds.
## Each is read back below.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "checkmake source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("checkmakeSource")
    check spec.url ==
      "https://github.com/checkmake/checkmake/archive/refs/tags/v0.3.2.tar.gz"
    check spec.hashHex ==
      "450412ba6500ef7c4c8a0150a5e1a3d2e76591ce9f37609bcbd5508298ad9bef"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("checkmakeSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "checkmakeSource"
    check artifacts[0].artifactName == "checkmake"
    check artifacts[0].kind == dakExecutable

  test "declares go at the module's go line and nothing else":
    let deps = registeredAuthoredNativeBuildDeps("checkmakeSource")
    check deps == @["go >=1.25"]

  test "stamps the tag and a fixed build time":
    check CheckmakeLdflags.contains("-X main.version=v0.3.2")
    # A wall-clock time here would make every build's bytes differ.
    check CheckmakeLdflags.contains("-X main.buildTime=1970-01-01T00:00:00Z")
    check CheckmakeLdflags.contains("-X main.builder=reprobuild")

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/checkmake` pins the v0.3.2 release binaries.
    check CheckmakeVersion == "0.3.2"
    check registeredFetchSpec("checkmakeSource").url.contains("/v0.3.2.")
