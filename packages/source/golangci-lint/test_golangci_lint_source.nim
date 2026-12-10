## Contract test for the `golangci-lint` from-source recipe and its interface.
##
## The source recipe and `packages/interfaces/golangci-lint` are two realizations of
## one package: they must pin the same release and publish the same command.
## The last suite runs a present build output; with none it is skipped.

import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import "../../interfaces/golangci-lint/repro" as iface
import ./repro as src

proc recipeCode(): string =
  ## The recipe with its comments removed, so prose cannot satisfy a check.
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

proc interfacePackage(): PackageDef =
  var hits: seq[PackageDef] = @[]
  for pkg in registeredPackages():
    if pkg.packageName == "golangci-lint":
      hits.add(pkg)
  doAssert hits.len == 1
  hits[0]

suite "golangci-lint source recipe":
  test "pins the upstream source archive":
    let spec = registeredFetchSpec("golangciLintSource")
    check spec.url == "https://github.com/golangci/golangci-lint/releases/download/v2.16.0/golangci-lint-2.16.0-source.tar.gz"
    check spec.hashHex == src.GolangciLintSourceSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("golangciLintSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "golangci-lint"
    check artifacts[0].kind == dakExecutable

  test "declares a new enough go and nothing else":
    var sawGo = false
    for dep in registeredNativeBuildDeps("golangciLintSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod's `go` line is a minimum toolchain.
        check dep == "go >=1.26"
      # cgo is off: no C toolchain, and no competing build driver.
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)
    check sawGo
    check "cgo = false" in recipeCode()

  test "the stamp is upstream's, dated by the commit rather than the clock":
    # main.go ignores the -X values unless main.date is set, and a
    # wall-clock date would make every build different bytes.
    check src.GolangciLintLdflags.startsWith("-s -w ")
    check "-X main.version=2.16.0" in src.GolangciLintLdflags
    check ("-X main.commit=" & src.GolangciLintCommit[0 ..< 8]) in
      src.GolangciLintLdflags
    check ("-X main.date=" & src.GolangciLintCommitDate) in
      src.GolangciLintLdflags
    check src.GolangciLintCommit.startsWith("4142a21e")
    check src.GolangciLintMainPackage == "./cmd/golangci-lint"

suite "golangci-lint interface":
  let pkg = interfacePackage()

  test "realizes the release the recipe builds":
    check iface.GolangciLintVersion == src.GolangciLintVersion
    check src.GolangciLintVersion == "2.16.0"

  test "nixpkgs at the canonical pin":
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#golangci-lint"
    check pkg.nixProvisioning[0].executablePath == "bin/golangci-lint"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "one Linux x86_64 release slice, naming the same command":
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.url == "https://github.com/golangci/golangci-lint/releases/download/v2.16.0/golangci-lint-2.16.0-linux-amd64.tar.gz"
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.executablePath == "golangci-lint"
    check slice.stripComponents == 1
    check slice.sha256.len == 64
    check slice.packageId == "golangci-lint@2.16.0"
    check slice.lockIdentity == "tarball:golangci-lint@2.16.0:linux-x86_64:sha256:" &
      slice.sha256
    check slice.detail.version == "2.16.0"

suite "golangci-lint build output":
  test "a present build output runs and reports the pinned release":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "golangci-lint"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/golangci-lint` first")
    else:
      let home = getTempDir() / "golangci-lint-source-test-home"
      createDir(home)
      let run = uncontrolledExecCmdEx(
        "env HOME=" & quoteShell(home) & " " & quoteShell(built) & " --version")
      checkpoint(run.output)
      check run.exitCode == 0
      check "golangci-lint has version 2.16.0 built with go" in run.output
