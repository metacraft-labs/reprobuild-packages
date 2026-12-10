## The `kubectx` from-source recipe and the `kubectx` interface: the pins a
## version bump has to move together, read back.
##
## The tag archive's URL and digest, the version stamped through `-ldflags`
## and the release `packages/interfaces/kubectx` fetches as binaries are
## separate literals; a bump that edited one and not the others would still
## compile. Each is checked below, and so is every release slice's identity:
## URL, `packageId`, platform and `lockIdentity` agree.

import std/[algorithm, sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro as kubectxRecipe
import ../../interfaces/kubectx/repro as kubectxInterface

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "kubectx source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("kubectxSource")
    check spec.url ==
      "https://github.com/ahmetb/kubectx/archive/refs/tags/v0.11.0.tar.gz"
    check spec.hashHex ==
      "1c8eb6b30c0067f89e5b2f9480865b0e3229a221fadddb644ce192d663c63907"
    check spec.hashHex == KubectxSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes kubectx and kubens":
    let artifacts = registeredArtifacts("kubectxSource")
    check artifacts.mapIt(it.artifactName).sorted == @["kubectx", "kubens"]
    for artifact in artifacts:
      check artifact.packageName == "kubectxSource"
      check artifact.kind == dakExecutable
    # Each command is its own `package main` under `cmd/`.
    check KubectxCommands[0] == ("kubectx", "./cmd/kubectx")
    check KubectxCommands[1] == ("kubens", "./cmd/kubens")

  test "declares go and nothing else":
    # `go.mod` declares `go 1.25.0`, a minimum toolchain. cgo is off, so no
    # C compiler is involved; a competing driver here would make the
    # from-source-go convention decline the recipe. The list also carries
    # the tools the fetch step runs, which the constructor adds.
    let deps = registeredNativeBuildDeps("kubectxSource")
    check "go >=1.25" in deps
    for dep in deps:
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)
    check registeredRuntimeDeps("kubectxSource").len == 0

  test "stamps the release the way upstream's build does":
    # Without the stamp both commands report `v0.0.0+unknown`.
    check KubectxLdflags == "-s -w -X main.version=0.11.0"

suite "kubectx interface":
  test "the Nix realization is the pinned nixpkgs attribute":
    let pkg = packageNamed("kubectx")
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#kubectx"
    check pkg.nixProvisioning[0].executablePath == "bin/kubectx"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "the release archives are the version the source recipe builds":
    # An alternative realization of one package, not a second package.
    let slices = packageNamed("kubectx").tarballProvisioning
    check slices.mapIt(it.cpu).sorted == @["aarch64", "x86_64"]
    for slice in slices:
      let arch = if slice.cpu == "x86_64": "x86_64" else: "arm64"
      check slice.url ==
        "https://github.com/ahmetb/kubectx/releases/download/v" &
        KubectxVersion & "/kubectx_v" & KubectxVersion & "_linux_" & arch &
        ".tar.gz"
      let expectedSha256 =
        if slice.cpu == "x86_64":
          "08e031c54fbffb3f100e904e4eae94bba2730fedf4869921fda79e4d7a8f5d4c"
        else:
          "1dac2072216689e773325cb7587b858ea7415706ebcf04e23bf80e7e70555340"
      check slice.sha256 == expectedSha256
      check slice.os == "linux"
      check slice.archiveType == "tar.gz"
      # `kubectx` and `LICENSE` sit at the archive's top level.
      check slice.stripComponents == 0
      check slice.executablePath == "kubectx"
      check slice.packageId == "kubectx@" & KubectxVersion
      check slice.detail.version == KubectxVersion
      check slice.lockIdentity == "tarball:kubectx@" & KubectxVersion &
        ":linux-" & slice.cpu & ":sha256:" & slice.sha256
