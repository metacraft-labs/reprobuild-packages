## The `go-task` from-source recipe.
##
## The tag archive, the command's package path under `cmd/`, the version
## stamp and the Go floor from `go.mod` cannot be derived from one another,
## and a bump that edited one and not the others would still compile. Each
## is read back below, from the registered recipe and from the `go build`
## command its build step runs.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/go-task/repro" as goTaskInterface

proc buildScript(actionId: string): string =
  ## The `sh -c` script of the registered action `actionId`.
  for action in registeredBuildActions():
    if action.id == actionId:
      for arg in action.call.arguments:
        if arg.name == "argv":
          let argv = arg.encodedValue.split('\x1f')
          doAssert argv.len == 3 and argv[0] == "sh" and argv[1] == "-c"
          return argv[2]
  raise newException(KeyError, "no action " & actionId)

suite "go-task source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("goTaskSource")
    check spec.kind == dfkTarball
    check spec.url == GoTaskSourceUrl
    check spec.url ==
      "https://github.com/go-task/task/archive/refs/tags/v3.55.0.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == GoTaskSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

    let versions = registeredVersions("goTaskSource")
    check versions.len == 1
    check versions[0].version == GoTaskVersion
    check versions[0].sourceRevision == "v" & GoTaskVersion
    check versions[0].sourceUrl == GoTaskSourceUrl
    check versions[0].sourceRepository == GoTaskSourceRepository

  test "declares go from the go.mod floor, and nothing at run time":
    check registeredAuthoredNativeBuildDeps("goTaskSource") ==
      @GoTaskNativeBuildDeps
    check registeredBuildDeps("goTaskSource").len == 0
    check registeredRuntimeDeps("goTaskSource").len == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("goTaskSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "goTaskSource"
    check artifacts[0].artifactName == "task"
    check artifacts[0].kind == dakExecutable

  test "builds ./cmd/task with cgo off and the version stamped":
    resetBuildActionRegistry()
    buildGoTaskSourcePackage()
    let ids = registeredBuildActions().mapIt(it.id)
    check "go-mod-download-goTaskSource" in ids
    let script = buildScript("go-build-goTaskSource")
    check "CGO_ENABLED=0 " in script
    check "GOPROXY=off " in script
    check "-ldflags \"" & GoTaskLdflags & "\"" in script
    check "internal/version.version=3.55.0" in GoTaskLdflags
    check script.endsWith("\"" & GoTaskMainPackage & "\"")
    check GoTaskMainPackage == "./cmd/task"

  test "realizes the version and command the release archive provides":
    # Another realization of one package: a consumer selecting either path
    # must get the same `task --version`.
    var slices = 0
    for pkg in registeredPackages():
      if pkg.packageName == "go-task":
        for slice in pkg.tarballProvisioning:
          inc slices
          check slice.packageId == "go-task@" & GoTaskVersion
          check slice.url.contains("/v" & GoTaskVersion & "/")
          check slice.executablePath == "task"
    check slices == 1
