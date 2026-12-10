## The `kubeconform` from-source recipe and the `kubeconform` interface: the
## pins a version bump has to move together, read back.
##
## The tag archive's URL and digest, the version stamped through `-ldflags`
## and the release `packages/interfaces/kubeconform` fetches as binaries are
## separate literals; a bump that edited one and not the others would still
## compile. Each is checked below, and so is every release slice's identity:
## URL, `packageId`, platform and `lockIdentity` agree.

import std/[algorithm, sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro as kubeconformRecipe
import ../../interfaces/kubeconform/repro as kubeconformInterface

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "kubeconform source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("kubeconformSource")
    check spec.url ==
      "https://github.com/yannh/kubeconform/archive/refs/tags/v0.8.0.tar.gz"
    check spec.hashHex ==
      "c345de9c3207f2d24628c64fe3cb9bed55c4248b12c181efe81ee907d6c994f2"
    check spec.hashHex == KubeconformSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("kubeconformSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "kubeconformSource"
    check artifacts[0].artifactName == "kubeconform"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    # `go.mod` declares `go 1.26`, a minimum toolchain. cgo is off, so no C
    # compiler is involved; a competing driver here would make the
    # from-source-go convention decline the recipe. The list also carries
    # the tools the fetch step runs, which the constructor adds.
    let deps = registeredNativeBuildDeps("kubeconformSource")
    check "go >=1.26" in deps
    for dep in deps:
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)
    check registeredRuntimeDeps("kubeconformSource").len == 0

  test "stamps the release the way upstream's build does":
    # Upstream stamps the tag, `v` included; without the stamp
    # `kubeconform -v` prints `development`.
    check KubeconformLdflags == "-s -w -X main.version=v0.8.0"

suite "kubeconform interface":
  test "the Nix realization is the pinned nixpkgs attribute":
    let pkg = packageNamed("kubeconform")
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#kubeconform"
    check pkg.nixProvisioning[0].executablePath == "bin/kubeconform"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "the release archives are the version the source recipe builds":
    # An alternative realization of one package, not a second package.
    let slices = packageNamed("kubeconform").tarballProvisioning
    check slices.mapIt(it.cpu).sorted == @["aarch64", "x86_64"]
    for slice in slices:
      let arch = if slice.cpu == "x86_64": "amd64" else: "arm64"
      check slice.url ==
        "https://github.com/yannh/kubeconform/releases/download/v" &
        KubeconformVersion & "/kubeconform-linux-" & arch & ".tar.gz"
      let expectedSha256 =
        if slice.cpu == "x86_64":
          "9bc2bffbf71f261128533edaf912153948b7ff238f9a531ae6d34466ec287883"
        else:
          "1f53fc8e81258197a35e8603054162a5af1de8c5af13746c71ab680d9534ed87"
      check slice.sha256 == expectedSha256
      check slice.os == "linux"
      check slice.archiveType == "tar.gz"
      # `kubeconform` and `LICENSE` sit at the archive's top level.
      check slice.stripComponents == 0
      check slice.executablePath == "kubeconform"
      check slice.packageId == "kubeconform@" & KubeconformVersion
      check slice.detail.version == KubeconformVersion
      check slice.lockIdentity == "tarball:kubeconform@" & KubeconformVersion &
        ":linux-" & slice.cpu & ":sha256:" & slice.sha256
