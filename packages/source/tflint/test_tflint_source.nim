## The `tflint` from-source recipe, and the interface it realizes.
##
## The recipe and `packages/interfaces/tflint` are two realizations of one
## package, so a bump that moved one and not the other would still compile;
## the last case reads both back. The Go floor is typed by hand from
## upstream's `go.mod`, so it is pinned here too.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/tflint/repro as tflintInterface

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "tflint source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("tflintSource")
    check spec.url ==
      "https://github.com/terraform-linters/tflint/archive/refs/tags/v0.66.0.tar.gz"
    check spec.hashHex ==
      "e67efd787f18bbcec641a9799f983bf1965a891fc77dc8cec5b9a24681daa7b6"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("tflintSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "tflintSource"
    check artifacts[0].artifactName == "tflint"
    check artifacts[0].kind == dakExecutable

  test "declares only the Go that go.mod requires":
    # `go 1.26.10` is a minimum toolchain. cgo is off, so no C compiler
    # belongs here either.
    let deps = registeredNativeBuildDeps("tflintSource")
    # The DSL appends the fetch edge's own tools (curl, tar, gzip,
    # sha256sum, ...); of the recipe's own declarations, Go is the one.
    check deps.filterIt(it == "go" or it.startsWith("go ")) ==
      @["go >=1.26.10"]
    for dep in deps:
      check dep.split(' ')[0] notin
        ["gcc", "cc", "clang", "zig", "cargo", "cmake", "meson", "mockgen"]

  test "strips like upstream and Nixpkgs, and stamps nothing":
    # The version is a constant in `tflint/meta.go`.
    check TflintLdflags == "-s -w"

  test "the interface's release archive is the same release":
    let pkg = packageNamed("tflint")
    check pkg.tarballProvisioning.len == 1
    for slice in pkg.tarballProvisioning:
      check slice.url == "https://github.com/terraform-linters/tflint/" &
        "releases/download/v" & TflintVersion & "/tflint_linux_amd64.zip"
      check slice.os == "linux"
      check slice.cpu == "x86_64"
      check slice.archiveType == "zip"
      # The zip holds the executable alone, at its root.
      check slice.stripComponents == 0
      check slice.executablePath == "tflint"
      check slice.packageId == "tflint@" & TflintVersion
      check slice.detail.version == TflintVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:tflint@" & TflintVersion &
        ":linux-x86_64:sha256:" & slice.sha256
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#tflint"
    check pkg.nixProvisioning[0].executablePath == "bin/tflint"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev
    check registeredFetchSpec("tflintSource").url.contains(
      "/v" & TflintVersion & ".tar.gz")
