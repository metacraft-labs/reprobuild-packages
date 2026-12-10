## The `k3d` interface, which has no from-source recipe yet: its release
## slices read back.
##
## Each slice spells its version, platform and digest several times over --
## in the URL, the `packageId`, the `cpu`/`os` pair and the `lockIdentity` --
## and each is typed by hand. A bump that updated one and not the others
## would still compile, so each is checked below. The digests themselves are
## checked against upstream's `checksums.txt`, as the interface's header
## records.

import std/[algorithm, sequtils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ../interfaces/k3d/repro as k3dInterface

const
  K3dVersion = "5.9.0"
  Published = [
    ("x86_64", "amd64",
      "06d8f25bc3a971c4eb29e0ff08429b180402db0f4dec838c9eac427e296800a0"),
    ("aarch64", "arm64",
      "03cde5cf23e6e8e67de5a039ecf26e5b85aca82fba3e5d13dadf904cd218a250"),
  ]

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "k3d interface":
  test "the Nix realization is the pinned nixpkgs attribute":
    let pkg = packageNamed("k3d")
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#k3d"
    check pkg.nixProvisioning[0].executablePath == "bin/k3d"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "each release binary is one Linux platform's, named k3d":
    let slices = packageNamed("k3d").tarballProvisioning
    check slices.len == Published.len
    check slices.mapIt(it.cpu).sorted == @["aarch64", "x86_64"]
    for (cpu, arch, sha256) in Published:
      let hits = slices.filterIt(it.cpu == cpu)
      check hits.len == 1
      if hits.len != 1:
        continue
      let slice = hits[0]
      check slice.url == "https://github.com/k3d-io/k3d/releases/download/v" &
        K3dVersion & "/k3d-linux-" & arch
      check slice.sha256 == sha256
      check slice.os == "linux"
      # A bare executable: realize names the download after
      # `executablePath`, so the command on PATH is `k3d`, not
      # `k3d-linux-<arch>`.
      check slice.archiveType == "raw"
      check slice.executablePath == "k3d"
      check slice.packageId == "k3d@" & K3dVersion
      check slice.detail.version == K3dVersion
      check slice.lockIdentity == "tarball:k3d@" & K3dVersion & ":linux-" &
        cpu & ":sha256:" & sha256
