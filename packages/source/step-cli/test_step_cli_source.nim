## The `step-cli` from-source recipe.
##
## Its source is upstream's own release-asset archive, which, unlike a
## GitHub tag archive, has no wrapping directory: a strip of one would drop
## `go.mod`'s directory and leave no module to build. The test reads that
## back, together with the single published command and the Go-only
## toolchain.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "step-cli source recipe":
  test "pins upstream's source archive":
    let spec = registeredFetchSpec("stepCliSource")
    check spec.url ==
      "https://github.com/smallstep/cli/releases/download/v0.31.0/step_0.31.0.tar.gz"
    check spec.hashHex == StepCliSourceSha256
    check spec.hashHex ==
      "28b8f239e4813566c68e92a7c00547dec0f3706da0c434e22a8048d012cb9246"
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("stepCliSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "stepCliSource"
    check artifacts[0].artifactName == "step"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    let deps = registeredNativeBuildDeps("stepCliSource")
    var sawGo = false
    for dep in deps:
      if dep.startsWith("go"):
        sawGo = true
        # go.mod's `go 1.26.0` is a minimum toolchain.
        check dep == "go >=1.26"
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("gcc")
      check not dep.startsWith("zig")
    check sawGo

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/step-cli` pins step_linux_0.31.0_amd64.tar.gz.
    check StepCliVersion == "0.31.0"
    check registeredFetchSpec("stepCliSource").url.contains("/v0.31.0/")

  test "the build date is fixed, not the wall clock":
    check StepCliReleaseDate == "2026-09-25T19:43:47Z"
