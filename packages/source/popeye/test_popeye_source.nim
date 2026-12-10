## The `popeye` from-source recipe and the `popeye` interface: the pins a
## version bump has to move together, read back.
##
## The tag archive's URL and digest, the version, commit and date stamped
## through `-ldflags` and the release `packages/interfaces/popeye` fetches as
## binaries are separate literals; a bump that edited one and not the others
## would still compile. Each is checked below, and so is every release
## slice's identity: URL, `packageId`, platform and `lockIdentity` agree.

import std/[algorithm, sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro as popeyeRecipe
import ../../interfaces/popeye/repro as popeyeInterface

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "popeye source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("popeyeSource")
    check spec.url ==
      "https://github.com/derailed/popeye/archive/refs/tags/v0.22.1.tar.gz"
    check spec.hashHex ==
      "f8eef3d6b9cda24f4d9bdc24620c1368cd6a749f1321a499e88b339258e01d92"
    check spec.hashHex == PopeyeSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("popeyeSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "popeyeSource"
    check artifacts[0].artifactName == "popeye"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    # `go.mod` declares `go 1.23.0`, a language floor only; the recipe asks
    # for Go 1.26, so tarball mode cannot pick the catalog's out-of-support
    # Go 1.23. cgo is off, so no C compiler is involved; a competing driver
    # here would make the from-source-go convention decline the recipe. The
    # list also carries the tools the fetch step runs, which the constructor
    # adds.
    let deps = registeredNativeBuildDeps("popeyeSource")
    check "go >=1.26" in deps
    check "go >=1.23" notin deps
    for dep in deps:
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)
    check registeredRuntimeDeps("popeyeSource").len == 0

  test "stamps the release the way upstream's build does":
    # Without the stamps `popeye version` prints `dev`, `dev` and `n/a`.
    # Upstream stamps the version without a `v`; the date is the commit's,
    # so two builds agree.
    check PopeyeCommit.len == 40
    check PopeyeLdflags == "-s -w" &
      " -X github.com/derailed/popeye/cmd.version=0.22.1" &
      " -X github.com/derailed/popeye/cmd.commit=" & PopeyeCommit &
      " -X github.com/derailed/popeye/cmd.date=2025-01-28T15:23:31Z"

suite "popeye interface":
  test "the Nix realization is the pinned nixpkgs attribute":
    let pkg = packageNamed("popeye")
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#popeye"
    check pkg.nixProvisioning[0].executablePath == "bin/popeye"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "the release archives are the version the source recipe builds":
    # An alternative realization of one package, not a second package.
    let slices = packageNamed("popeye").tarballProvisioning
    check slices.mapIt(it.cpu).sorted == @["aarch64", "x86_64"]
    for slice in slices:
      let arch = if slice.cpu == "x86_64": "amd64" else: "arm64"
      check slice.url ==
        "https://github.com/derailed/popeye/releases/download/v" &
        PopeyeVersion & "/popeye_linux_" & arch & ".tar.gz"
      let expectedSha256 =
        if slice.cpu == "x86_64":
          "d58a3c0ba45805d452c32628320eecdcb5172fd5f42c82e12aeecc7a17eb930b"
        else:
          "5188b0b521966113580f0fef7769173af6303061dee10df247536f9bb55fe988"
      check slice.sha256 == expectedSha256
      check slice.os == "linux"
      check slice.archiveType == "tar.gz"
      # `popeye`, `LICENSE` and `README.md` sit at the archive's top level.
      check slice.stripComponents == 0
      check slice.executablePath == "popeye"
      check slice.packageId == "popeye@" & PopeyeVersion
      check slice.detail.version == PopeyeVersion
      check slice.lockIdentity == "tarball:popeye@" & PopeyeVersion &
        ":linux-" & slice.cpu & ":sha256:" & slice.sha256
