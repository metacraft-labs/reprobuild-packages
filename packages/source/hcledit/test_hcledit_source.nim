## The `hcledit` from-source recipe, and the interface it realizes.
##
## The recipe and `packages/interfaces/hcledit` are two realizations of one
## package, so a bump that moved one and not the other would still compile;
## the last case reads both back.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/hcledit/repro as hcleditInterface

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "hcledit source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("hcleditSource")
    check spec.url ==
      "https://github.com/minamijoyo/hcledit/archive/refs/tags/v0.2.19.tar.gz"
    check spec.hashHex ==
      "c89c66d480caa4365ba6318580964e551ce89b52087c44c6d73daa8a5d83623b"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("hcleditSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "hcleditSource"
    check artifacts[0].artifactName == "hcledit"
    check artifacts[0].kind == dakExecutable

  test "declares only the Go that go.mod requires":
    # `go 1.26.0` is a minimum toolchain. cgo is off, so no C compiler
    # belongs here either.
    let deps = registeredNativeBuildDeps("hcleditSource")
    # The DSL appends the fetch edge's own tools (curl, tar, gzip,
    # sha256sum, ...); of the recipe's own declarations, Go is the one.
    check deps.filterIt(it == "go" or it.startsWith("go ")) ==
      @["go >=1.26"]
    for dep in deps:
      check dep.split(' ')[0] notin
        ["gcc", "cc", "clang", "zig", "cargo", "cmake", "meson", "mockgen"]

  test "the interface's release archive is the same release":
    let pkg = packageNamed("hcledit")
    check pkg.tarballProvisioning.len == 1
    for slice in pkg.tarballProvisioning:
      check slice.url == "https://github.com/minamijoyo/hcledit/" &
        "releases/download/v" & HcleditVersion & "/hcledit_" &
        HcleditVersion & "_linux_amd64.tar.gz"
      check slice.os == "linux"
      check slice.cpu == "x86_64"
      check slice.archiveType == "tar.gz"
      # The executable sits at the archive's root.
      check slice.stripComponents == 0
      check slice.executablePath == "hcledit"
      check slice.packageId == "hcledit@" & HcleditVersion
      check slice.detail.version == HcleditVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:hcledit@" & HcleditVersion &
        ":linux-x86_64:sha256:" & slice.sha256
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#hcledit"
    check pkg.nixProvisioning[0].executablePath == "bin/hcledit"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev
    check registeredFetchSpec("hcleditSource").url.contains(
      "/v" & HcleditVersion & ".tar.gz")
