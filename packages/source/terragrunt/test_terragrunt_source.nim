## The `terragrunt` from-source recipe, and the interface it realizes.
##
## The recipe and `packages/interfaces/terragrunt` are two realizations of
## one package, so a bump that moved one and not the other would still
## compile; the last case reads both back. The version stamp is load-bearing
## (without it `terragrunt --version` prints `latest`) and its variable path
## is typed by hand from upstream's Makefile, so it is pinned here too.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/terragrunt/repro as terragruntInterface

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "terragrunt source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("terragruntSource")
    check spec.url ==
      "https://github.com/gruntwork-io/terragrunt/archive/refs/tags/v1.1.3.tar.gz"
    check spec.hashHex ==
      "1c3cf49a69de95dc7d7214ec2545be15522ca9a2e76dee0200da85f2e87a7848"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("terragruntSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "terragruntSource"
    check artifacts[0].artifactName == "terragrunt"
    check artifacts[0].kind == dakExecutable

  test "declares only the Go that go.mod requires":
    # `go 1.26` is a minimum toolchain; 1.1.4 and later need 1.27, which is
    # why the recipe pins 1.1.3. cgo is off, so no C compiler belongs here,
    # and no mockgen: the generated mocks are committed and test-only.
    let deps = registeredNativeBuildDeps("terragruntSource")
    # The DSL appends the fetch edge's own tools (curl, tar, gzip,
    # sha256sum, ...); of the recipe's own declarations, Go is the one.
    check deps.filterIt(it == "go" or it.startsWith("go ")) ==
      @["go >=1.26"]
    for dep in deps:
      check dep.split(' ')[0] notin
        ["gcc", "cc", "clang", "zig", "cargo", "cmake", "meson", "mockgen"]

  test "stamps the tag into internal/version, as upstream's Makefile does":
    check TerragruntCommit.len == 40
    check TerragruntLdflags == "-s -w -X " &
      "github.com/gruntwork-io/terragrunt/internal/version.Version=v1.1.3"

  test "the interface's release binary is the same release":
    let pkg = packageNamed("terragrunt")
    check pkg.tarballProvisioning.len == 1
    for slice in pkg.tarballProvisioning:
      check slice.url == "https://github.com/gruntwork-io/terragrunt/" &
        "releases/download/v" & TerragruntVersion & "/terragrunt_linux_amd64"
      check slice.os == "linux"
      check slice.cpu == "x86_64"
      # A bare executable: realization renames the platform-suffixed
      # download to the declared command.
      check slice.archiveType == "raw"
      check slice.executablePath == "terragrunt"
      check slice.packageId == "terragrunt@" & TerragruntVersion
      check slice.detail.version == TerragruntVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:terragrunt@" & TerragruntVersion &
        ":linux-x86_64:sha256:" & slice.sha256
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#terragrunt"
    check pkg.nixProvisioning[0].executablePath == "bin/terragrunt"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev
    check registeredFetchSpec("terragruntSource").url.contains(
      "/v" & TerragruntVersion & ".tar.gz")
