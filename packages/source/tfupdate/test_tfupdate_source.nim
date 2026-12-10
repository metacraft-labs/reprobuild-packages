## The `tfupdate` from-source recipe, and the interface it realizes.
##
## The recipe and `packages/interfaces/tfupdate` are two realizations of one
## package, so a bump that moved one and not the other would still compile;
## the last case reads both back.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/tfupdate/repro as tfupdateInterface

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "tfupdate source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("tfupdateSource")
    check spec.url ==
      "https://github.com/minamijoyo/tfupdate/archive/refs/tags/v0.10.3.tar.gz"
    check spec.hashHex ==
      "66d0aebdbd41c82d39edb6f2b241bb194fe7a03c162a555c6baa8f8ab7c794f6"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("tfupdateSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "tfupdateSource"
    check artifacts[0].artifactName == "tfupdate"
    check artifacts[0].kind == dakExecutable

  test "declares only the Go that go.mod requires":
    # `go 1.25.0` is a minimum toolchain. cgo is off, so no C compiler
    # belongs here either.
    let deps = registeredNativeBuildDeps("tfupdateSource")
    # The DSL appends the fetch edge's own tools (curl, tar, gzip,
    # sha256sum, ...); of the recipe's own declarations, Go is the one.
    check deps.filterIt(it == "go" or it.startsWith("go ")) ==
      @["go >=1.25"]
    for dep in deps:
      check dep.split(' ')[0] notin
        ["gcc", "cc", "clang", "zig", "cargo", "cmake", "meson", "mockgen"]

  test "the interface's release archive is the same release":
    let pkg = packageNamed("tfupdate")
    check pkg.tarballProvisioning.len == 1
    for slice in pkg.tarballProvisioning:
      check slice.url == "https://github.com/minamijoyo/tfupdate/" &
        "releases/download/v" & TfupdateVersion & "/tfupdate_" &
        TfupdateVersion & "_linux_amd64.tar.gz"
      check slice.os == "linux"
      check slice.cpu == "x86_64"
      check slice.archiveType == "tar.gz"
      # The executable sits at the archive's root.
      check slice.stripComponents == 0
      check slice.executablePath == "tfupdate"
      check slice.packageId == "tfupdate@" & TfupdateVersion
      check slice.detail.version == TfupdateVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:tfupdate@" & TfupdateVersion &
        ":linux-x86_64:sha256:" & slice.sha256
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#tfupdate"
    check pkg.nixProvisioning[0].executablePath == "bin/tfupdate"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev
    check registeredFetchSpec("tfupdateSource").url.contains(
      "/v" & TfupdateVersion & ".tar.gz")
