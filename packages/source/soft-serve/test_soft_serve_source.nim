## The `soft-serve` from-source recipe, and the interface it realizes.
##
## Facts that cannot be derived from one another, each read back: the
## release source archive and its digest, that the archive has no directory
## to strip, the command's package path (`./cmd/soft`, a command named
## `soft` in a package named `soft-serve`), the version stamp the archive
## realization also carries, and the runtime tools the server runs. The last
## suite runs a present build output's `soft --version`.

import std/[os, sequtils, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import "../../interfaces/soft-serve/repro" as softServeInterface

const
  ReleaseBase =
    "https://github.com/charmbracelet/soft-serve/releases/download/v0.12.4/"

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

proc recipeCode(): string =
  ## `repro.nim` without its comment lines, so a check reads code only.
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

suite "soft-serve source recipe":
  test "pins upstream's release source archive":
    let spec = registeredFetchSpec("softServeSource")
    check spec.url == ReleaseBase & "soft-serve-0.12.4.tar.gz"
    check spec.hashHex ==
      "5c6d2668ac06aeda8c6e8c0eaf19c4ef33557869426a187ec8e9b6e0350ba400"
    check spec.hashHex == SoftServeSourceSha256
    # goreleaser's source archive has no `<repo>-<version>` directory: a
    # strip of one would drop `go.mod` and every other top-level file.
    check spec.extractStrip == 0

  test "publishes the single command, soft":
    let artifacts = registeredArtifacts("softServeSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "softServeSource"
    check artifacts[0].artifactName == "soft"
    check artifacts[0].kind == dakExecutable

  test "declares go at the go.mod toolchain floor and no C compiler":
    # cgo is off (the SQLite driver is pure Go), so a C compiler here would
    # be a dependency the recipe does not declare. `toolchain go1.26.10` is
    # the floor: an older `go` would try to download that toolchain.
    # The fetch step adds its own tools (curl, tar, ...) to this list;
    # the recipe's own declaration is the one Go constraint.
    let deps = registeredNativeBuildDeps("softServeSource")
    check deps.filterIt(it == "go" or it.startsWith("go ")) == @["go >=1.26.10"]
    for dep in deps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("zig")

  test "declares the tools the server runs":
    # `git` serves every fetch and push; the hooks it writes run in bash.
    check registeredRuntimeDeps("softServeSource") == @["git", "bash"]

  test "stamps what upstream's release build stamps":
    check SoftServeLdflags == "-s -w -X main.Version=v0.12.4" &
      " -X main.CommitSHA=52ba4c852667ff464675b0876fcb1ca2da257dce" &
      " -X main.CommitDate=2026-10-23T06:56:02Z"

  test "the recipe code builds ./cmd/soft with cgo off":
    let code = recipeCode()
    check "mainPackage = \"./cmd/soft\"" in code
    check "ldflags = SoftServeLdflags" in code
    check "cgo = false" in code
    check "staticCgo" notin code

suite "soft-serve interface":
  test "the Nix arm is nixpkgs' soft-serve and its soft command":
    let pkg = interfaceNamed("soft-serve")
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#soft-serve"
    check pkg.nixProvisioning[0].executablePath == "bin/soft"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "every archive arm is the recipe's release and agrees with itself":
    let pkg = interfaceNamed("soft-serve")
    check pkg.tarballProvisioning.len == 5
    for slice in pkg.tarballProvisioning:
      checkpoint(slice.os & "-" & slice.cpu & ": " & slice.url)
      check slice.url.startsWith(ReleaseBase & "soft-serve_" &
        SoftServeVersion & "_")
      check slice.packageId == "soft-serve@" & SoftServeVersion
      check slice.detail.version == SoftServeVersion
      check slice.sha256.len == 64
      check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
      check slice.lockIdentity == "tarball:soft-serve@" & SoftServeVersion &
        ":" & slice.os & "-" & slice.cpu & ":sha256:" & slice.sha256
      # Every archive wraps its files in `soft-serve_<version>_<OS>_<arch>/`.
      check slice.stripComponents == 1
      if slice.os == "windows":
        check slice.archiveType == "zip"
        check slice.executablePath == "soft.exe"
      else:
        check slice.archiveType == "tar.gz"
        check slice.executablePath == "soft"

  test "no platform is claimed twice":
    var seen: seq[string]
    for slice in interfaceNamed("soft-serve").tarballProvisioning:
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
    check seen.len == 5

suite "soft-serve build output":
  test "a present build output reports the release":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "soft"
    if not fileExists(built):
      skip("no build output in this checkout; run " &
        "`repro build packages/source/soft-serve` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " --version")
      checkpoint(version.output)
      check version.exitCode == 0
      check version.output.strip() == "soft version v0.12.4 (52ba4c8)"
