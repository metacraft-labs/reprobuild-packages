## The `kubeseal` from-source recipe and the `kubeseal` interface: the pins
## a version bump has to move together, read back.
##
## The tag archive's URL and digest, the version stamped through `-ldflags`
## and the release `packages/interfaces/kubeseal` fetches as binaries are
## separate literals; a bump that edited one and not the others would still
## compile. Each is checked below, and so is every release slice's identity:
## URL, `packageId`, platform and `lockIdentity` agree.

import std/[algorithm, sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro as kubesealRecipe
import ../../interfaces/kubeseal/repro as kubesealInterface

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "kubeseal source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("kubesealSource")
    check spec.url == "https://github.com/bitnami-labs/sealed-secrets/" &
      "archive/refs/tags/v0.40.0.tar.gz"
    check spec.hashHex ==
      "d80d44401f3516d2b31c3e51dcd0826ad8ae90d976c2e86010be2c665ff23d99"
    check spec.hashHex == KubesealSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("kubesealSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "kubesealSource"
    check artifacts[0].artifactName == "kubeseal"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    # `go.mod` declares `go 1.26.8`, a minimum toolchain. cgo is off, so no
    # C compiler is involved; a competing driver here would make the
    # from-source-go convention decline the recipe. The list also carries
    # the tools the fetch step runs, which the constructor adds.
    let deps = registeredNativeBuildDeps("kubesealSource")
    check "go >=1.26.8" in deps
    for dep in deps:
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)
    check registeredRuntimeDeps("kubesealSource").len == 0

  test "stamps the release the way upstream's build does":
    # Without the stamp `kubeseal --version` falls back to the module's
    # build information, which a tarball build does not carry: `UNKNOWN`.
    check KubesealLdflags == "-s -w -X main.VERSION=0.40.0"

suite "kubeseal interface":
  test "the Nix realization is the pinned nixpkgs attribute":
    let pkg = packageNamed("kubeseal")
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#kubeseal"
    check pkg.nixProvisioning[0].executablePath == "bin/kubeseal"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "the release archives are the version the source recipe builds":
    # An alternative realization of one package, not a second package.
    let slices = packageNamed("kubeseal").tarballProvisioning
    check slices.mapIt(it.cpu).sorted == @["aarch64", "x86_64"]
    for slice in slices:
      let arch = if slice.cpu == "x86_64": "amd64" else: "arm64"
      check slice.url ==
        "https://github.com/bitnami-labs/sealed-secrets/releases/download/v" &
        KubesealVersion & "/kubeseal-" & KubesealVersion & "-linux-" & arch &
        ".tar.gz"
      let expectedSha256 =
        if slice.cpu == "x86_64":
          "9314c35916646e9d59c8f06b1314574b4e79c4d76f079433607ed7b697bb5eb7"
        else:
          "d82f01e9226d194ca7ebc13e3619edefd596b5b433582bcec3d5a8e8b1a03123"
      check slice.sha256 == expectedSha256
      check slice.os == "linux"
      check slice.archiveType == "tar.gz"
      # `kubeseal`, `LICENSE` and `README.md` sit at the archive's top level.
      check slice.stripComponents == 0
      check slice.executablePath == "kubeseal"
      check slice.packageId == "kubeseal@" & KubesealVersion
      check slice.detail.version == KubesealVersion
      check slice.lockIdentity == "tarball:kubeseal@" & KubesealVersion &
        ":linux-" & slice.cpu & ":sha256:" & slice.sha256
