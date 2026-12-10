## The `terraform-docs` from-source recipe, and the interface it realizes.
##
## The recipe and `packages/interfaces/terraform-docs` are two realizations
## of one package, so a bump that moved one and not the other would still
## compile; the last case reads both back. The Go floor and the version
## stamp are typed by hand from upstream's `go.mod` and GoReleaser
## configuration, so they are pinned here too.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import "../../interfaces/terraform-docs/repro" as terraformDocsInterface

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "terraform-docs source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("terraformDocsSource")
    check spec.url == "https://github.com/terraform-docs/terraform-docs/" &
      "archive/refs/tags/v0.24.0.tar.gz"
    check spec.hashHex ==
      "e3c971a1f2a02732d964e19e65c901b4e02cca62c4b748c05d22e9690d055540"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("terraformDocsSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "terraformDocsSource"
    check artifacts[0].artifactName == "terraform-docs"
    check artifacts[0].kind == dakExecutable

  test "declares only a Go that satisfies go.mod's toolchain line":
    # `go 1.25.0` with `toolchain go1.25.8`: an older Go would fetch
    # go1.25.8 by itself, a compiler the recipe does not declare. cgo is
    # off, so no C compiler belongs here either.
    let deps = registeredNativeBuildDeps("terraformDocsSource")
    # The DSL appends the fetch edge's own tools (curl, tar, gzip,
    # sha256sum, ...); of the recipe's own declarations, Go is the one.
    check deps.filterIt(it == "go" or it.startsWith("go ")) ==
      @["go >=1.25.8"]
    for dep in deps:
      check dep.split(' ')[0] notin
        ["gcc", "cc", "clang", "zig", "cargo", "cmake", "meson", "mockgen"]

  test "strips like upstream and stamps upstream's short commit":
    # `--version` then reads `terraform-docs version v0.24.0 9d44551 ...`,
    # as upstream's release binary does.
    check TerraformDocsCommit.len == 40
    check TerraformDocsLdflags == "-s -w -X " &
      "github.com/terraform-docs/terraform-docs/internal/version.commit=9d44551"

  test "the interface's release archive is the same release":
    let pkg = packageNamed("terraform-docs")
    check pkg.tarballProvisioning.len == 1
    for slice in pkg.tarballProvisioning:
      check slice.url == "https://github.com/terraform-docs/terraform-docs/" &
        "releases/download/v" & TerraformDocsVersion & "/terraform-docs-v" &
        TerraformDocsVersion & "-linux-amd64.tar.gz"
      check slice.os == "linux"
      check slice.cpu == "x86_64"
      check slice.archiveType == "tar.gz"
      # The executable sits at the archive's root.
      check slice.stripComponents == 0
      check slice.executablePath == "terraform-docs"
      check slice.packageId == "terraform-docs@" & TerraformDocsVersion
      check slice.detail.version == TerraformDocsVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:terraform-docs@" &
        TerraformDocsVersion & ":linux-x86_64:sha256:" & slice.sha256
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#terraform-docs"
    check pkg.nixProvisioning[0].executablePath == "bin/terraform-docs"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev
    check registeredFetchSpec("terraformDocsSource").url.contains(
      "/v" & TerraformDocsVersion & ".tar.gz")
