## Contract test for the `delve` from-source recipe and its interface.
##
## The source recipe and `packages/interfaces/delve` are two realizations of
## one package: they must pin the same release and publish the same command.
## The last suite runs a present build output; with none it is skipped.

import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import "../../interfaces/delve/repro" as iface
import ./repro as src

proc recipeCode(): string =
  ## The recipe with its comments removed, so prose cannot satisfy a check.
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

proc interfacePackage(): PackageDef =
  var hits: seq[PackageDef] = @[]
  for pkg in registeredPackages():
    if pkg.packageName == "delve":
      hits.add(pkg)
  doAssert hits.len == 1
  hits[0]

suite "delve source recipe":
  test "pins the upstream source archive":
    let spec = registeredFetchSpec("delveSource")
    check spec.url == "https://github.com/go-delve/delve/archive/refs/tags/v1.27.2.tar.gz"
    check spec.hashHex == src.DelveSourceSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("delveSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "dlv"
    check artifacts[0].kind == dakExecutable

  test "declares a new enough go and nothing else":
    var sawGo = false
    for dep in registeredNativeBuildDeps("delveSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod's `go` line is a minimum toolchain.
        check dep == "go >=1.25"
      # cgo is off: no C toolchain, and no competing build driver.
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)
    check sawGo
    check "cgo = false" in recipeCode()

  test "the Build line is the pinned commit":
    check src.DelveLdflags.startsWith("-s -w ")
    check ("-X main.Build=" & src.DelveCommit) in src.DelveLdflags
    check src.DelveCommit.len == 40
    check src.DelveMainPackage == "./cmd/dlv"

suite "delve interface":
  let pkg = interfacePackage()

  test "realizes the release the recipe builds":
    check iface.DelveVersion == src.DelveVersion
    check src.DelveVersion == "1.27.2"

  test "nixpkgs at the canonical pin":
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#delve"
    check pkg.nixProvisioning[0].executablePath == "bin/dlv"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "one Linux x86_64 release slice, naming the same command":
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.url == "https://github.com/go-delve/delve/releases/download/v1.27.2/dlv_1.27.2_linux_amd64.tar.gz"
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.executablePath == "dlv"
    check slice.stripComponents == 0
    check slice.sha256.len == 64
    check slice.packageId == "delve@1.27.2"
    check slice.lockIdentity == "tarball:delve@1.27.2:linux-x86_64:sha256:" &
      slice.sha256
    check slice.detail.version == "1.27.2"

suite "delve build output":
  test "a present build output runs and reports the pinned release":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "dlv"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/delve` first")
    else:
      let home = getTempDir() / "delve-source-test-home"
      createDir(home)
      let run = uncontrolledExecCmdEx(
        "env HOME=" & quoteShell(home) & " " & quoteShell(built) & " version")
      checkpoint(run.output)
      check run.exitCode == 0
      check "Version: 1.27.2" in run.output
