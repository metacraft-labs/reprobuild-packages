## The `cheat` from-source recipe and its interface.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/cheat/repro as cheatInterface

proc argvOf(action: BuildActionDef): string =
  for arg in action.call.arguments:
    if arg.name == "argv":
      return arg.encodedValue.replace('\x1f', ' ')

suite "cheat source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("cheatSource")
    check spec.url ==
      "https://github.com/cheat/cheat/archive/refs/tags/5.1.0.tar.gz"
    check spec.hashHex == CheatSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The tag archive wraps its tree in one `cheat-<version>` directory.
    check spec.extractStrip == 1

    let versions = registeredVersions("cheatSource")
    check versions.len == 1
    check versions[0].version == CheatVersion
    # Upstream's tags carry no `v` prefix.
    check versions[0].sourceRevision == CheatVersion
    check versions[0].sourceRepository == CheatSourceRepository

  test "publishes the single command":
    let artifacts = registeredArtifacts("cheatSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "cheatSource"
    check artifacts[0].artifactName == "cheat"
    check artifacts[0].kind == dakExecutable

  test "declares the go floor the module needs and nothing else":
    # `go.mod` declares `go 1.26`; an older toolchain refuses the module.
    check registeredAuthoredNativeBuildDeps("cheatSource") ==
      @CheatNativeBuildDeps
    check registeredBuildDeps("cheatSource").len == 0
    check registeredRuntimeDeps("cheatSource").len == 0

  test "builds the command package through go":
    resetBuildActionRegistry()
    buildCheatSourcePackage()
    let actions = registeredBuildActions()
    let builds = actions.filterIt("go build " in it.argvOf())
    check builds.len == 1
    if builds.len == 1:
      # The command lives under `cmd/`, and cgo stays off.
      check "\"./cmd/cheat\"" in builds[0].argvOf()
      check "CGO_ENABLED=0 " in builds[0].argvOf()
    for action in actions:
      check action.call.packageName notin ["make", "meson", "cmake", "cargo"]

suite "cheat interface":
  test "names the package without a realization of its own":
    let hits = registeredPackages().filterIt(it.packageName == "cheat")
    check hits.len == 1
    if hits.len == 1:
      # The pinned nixpkgs carries an older release, and upstream's Linux
      # assets are gzip-compressed executables.
      check hits[0].nixProvisioning.len == 0
      check hits[0].tarballProvisioning.len == 0
