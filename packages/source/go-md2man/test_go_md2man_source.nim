## The `go-md2man` from-source recipe and its interface.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import "../../interfaces/go-md2man/repro" as goMd2manInterface

proc argvOf(action: BuildActionDef): string =
  for arg in action.call.arguments:
    if arg.name == "argv":
      return arg.encodedValue.replace('\x1f', ' ')

suite "go-md2man source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("goMd2manSource")
    check spec.url ==
      "https://github.com/cpuguy83/go-md2man/archive/refs/tags/v2.0.7.tar.gz"
    check spec.hashHex == GoMd2manSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The tag archive wraps its tree in one `go-md2man-<version>` directory.
    check spec.extractStrip == 1

    let versions = registeredVersions("goMd2manSource")
    check versions.len == 1
    check versions[0].version == GoMd2manVersion
    check versions[0].sourceRevision == "v" & GoMd2manVersion
    check versions[0].sourceRepository == GoMd2manSourceRepository

  test "publishes the single command":
    let artifacts = registeredArtifacts("goMd2manSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "goMd2manSource"
    check artifacts[0].artifactName == "go-md2man"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    check registeredAuthoredNativeBuildDeps("goMd2manSource") ==
      @GoMd2manNativeBuildDeps
    check registeredBuildDeps("goMd2manSource").len == 0
    check registeredRuntimeDeps("goMd2manSource").len == 0

  test "builds the module root through go":
    resetBuildActionRegistry()
    buildGoMd2manSourcePackage()
    let actions = registeredBuildActions()
    let builds = actions.filterIt("go build " in it.argvOf())
    check builds.len == 1
    if builds.len == 1:
      # The main package is the module root, and cgo stays off.
      check " \".\"" in builds[0].argvOf()
      check "CGO_ENABLED=0 " in builds[0].argvOf()
    for action in actions:
      check action.call.packageName notin ["make", "meson", "cmake", "cargo"]

suite "go-md2man interface":
  test "realizes through the pinned nixpkgs at the same release":
    let hits = registeredPackages().filterIt(it.packageName == "go-md2man")
    check hits.len == 1
    if hits.len == 1:
      check hits[0].nixProvisioning.len == 1
      check hits[0].nixProvisioning[0].selector == "nixpkgs#go-md2man"
      check hits[0].nixProvisioning[0].executablePath == "bin/go-md2man"
      # Upstream publishes no binaries.
      check hits[0].tarballProvisioning.len == 0
