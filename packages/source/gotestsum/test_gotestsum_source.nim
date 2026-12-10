## Contract test for the `gotestsum` from-source recipe and its interface.
##
## The source recipe and `packages/interfaces/gotestsum` are two realizations of
## one package: they must pin the same release and publish the same command.
## The last suite runs a present build output; with none it is skipped.

import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import "../../interfaces/gotestsum/repro" as iface
import ./repro as src

proc recipeCode(): string =
  ## The recipe with its comments removed, so prose cannot satisfy a check.
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

proc interfacePackage(): PackageDef =
  var hits: seq[PackageDef] = @[]
  for pkg in registeredPackages():
    if pkg.packageName == "gotestsum":
      hits.add(pkg)
  doAssert hits.len == 1
  hits[0]

suite "gotestsum source recipe":
  test "pins the upstream source archive":
    let spec = registeredFetchSpec("gotestsumSource")
    check spec.url == "https://github.com/gotestyourself/gotestsum/archive/refs/tags/v1.13.0.tar.gz"
    check spec.hashHex == src.GotestsumSourceSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("gotestsumSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "gotestsum"
    check artifacts[0].kind == dakExecutable

  test "declares a new enough go and nothing else":
    var sawGo = false
    for dep in registeredNativeBuildDeps("gotestsumSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod's `go` line is a minimum toolchain.
        check dep == "go >=1.24"
      # cgo is off: no C toolchain, and no competing build driver.
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)
    check sawGo
    check "cgo = false" in recipeCode()

  test "no version flag that 1.13.0 would ignore":
    # 1.13.0 has no `cmd.version` variable; an -X naming it is a no-op
    # that reads as a stamp.
    check src.GotestsumLdflags == "-s -w"
    check "cmd.version" notin recipeCode()
    check src.GotestsumCommit.len == 40

suite "gotestsum interface":
  let pkg = interfacePackage()

  test "realizes the release the recipe builds":
    check iface.GotestsumVersion == src.GotestsumVersion
    check src.GotestsumVersion == "1.13.0"

  test "nixpkgs at the canonical pin":
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#gotestsum"
    check pkg.nixProvisioning[0].executablePath == "bin/gotestsum"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "one Linux x86_64 release slice, naming the same command":
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.url == "https://github.com/gotestyourself/gotestsum/releases/download/v1.13.0/gotestsum_1.13.0_linux_amd64.tar.gz"
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.executablePath == "gotestsum"
    check slice.stripComponents == 0
    check slice.sha256.len == 64
    check slice.packageId == "gotestsum@1.13.0"
    check slice.lockIdentity == "tarball:gotestsum@1.13.0:linux-x86_64:sha256:" &
      slice.sha256
    check slice.detail.version == "1.13.0"

suite "gotestsum build output":
  test "a present build output runs and reports the pinned release":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "gotestsum"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/gotestsum` first")
    else:
      let home = getTempDir() / "gotestsum-source-test-home"
      createDir(home)
      let run = uncontrolledExecCmdEx(
        "env HOME=" & quoteShell(home) & " " & quoteShell(built) & " --version")
      checkpoint(run.output)
      check run.exitCode == 0
      check "gotestsum version " in run.output
