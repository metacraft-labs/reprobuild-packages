## Contract test for the `gofumpt` from-source recipe and its interface.
##
## The source recipe and `packages/interfaces/gofumpt` are two realizations of
## one package: they must pin the same release and publish the same command.
## The last suite runs a present build output; with none it is skipped.

import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import "../../interfaces/gofumpt/repro" as iface
import ./repro as src

proc recipeCode(): string =
  ## The recipe with its comments removed, so prose cannot satisfy a check.
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

proc interfacePackage(): PackageDef =
  var hits: seq[PackageDef] = @[]
  for pkg in registeredPackages():
    if pkg.packageName == "gofumpt":
      hits.add(pkg)
  doAssert hits.len == 1
  hits[0]

suite "gofumpt source recipe":
  test "pins the upstream source archive":
    let spec = registeredFetchSpec("gofumptSource")
    check spec.url == "https://github.com/mvdan/gofumpt/archive/refs/tags/v0.12.0.tar.gz"
    check spec.hashHex == src.GofumptSourceSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("gofumptSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "gofumpt"
    check artifacts[0].kind == dakExecutable

  test "declares a new enough go and nothing else":
    var sawGo = false
    for dep in registeredNativeBuildDeps("gofumptSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod's `go` line is a minimum toolchain.
        check dep == "go >=1.26"
      # cgo is off: no C toolchain, and no competing build driver.
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)
    check sawGo
    check "cgo = false" in recipeCode()

  test "the version is stamped as nixpkgs stamps it":
    # Without it a tarball build reports `(devel)`.
    check src.GofumptLdflags == "-s -X main.version=v0.12.0"
    check src.GofumptCommit.len == 40

suite "gofumpt interface":
  let pkg = interfacePackage()

  test "realizes the release the recipe builds":
    check iface.GofumptVersion == src.GofumptVersion
    check src.GofumptVersion == "0.12.0"

  test "nixpkgs at the canonical pin":
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#gofumpt"
    check pkg.nixProvisioning[0].executablePath == "bin/gofumpt"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "one Linux x86_64 release slice, naming the same command":
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.url == "https://github.com/mvdan/gofumpt/releases/download/v0.12.0/gofumpt_v0.12.0_linux_amd64"
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.executablePath == "gofumpt"
    check slice.stripComponents == 0
    check slice.sha256.len == 64
    check slice.packageId == "gofumpt@0.12.0"
    check slice.lockIdentity == "tarball:gofumpt@0.12.0:linux-x86_64:sha256:" &
      slice.sha256
    check slice.detail.version == "0.12.0"

suite "gofumpt build output":
  test "a present build output runs and reports the pinned release":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "gofumpt"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/gofumpt` first")
    else:
      let home = getTempDir() / "gofumpt-source-test-home"
      createDir(home)
      let run = uncontrolledExecCmdEx(
        "env HOME=" & quoteShell(home) & " " & quoteShell(built) & " -version")
      checkpoint(run.output)
      check run.exitCode == 0
      check "v0.12.0 (go" in run.output
