## The `krew` from-source recipe and the `krew` interface: the pins a version
## bump has to move together, read back.
##
## The tag archive's URL and digest, the tag and commit stamped through
## `-ldflags` and the release `packages/interfaces/krew` fetches as binaries
## are separate literals; a bump that edited one and not the others would
## still compile. Each is checked below, and so is every release slice's
## identity: URL, `packageId`, platform and `lockIdentity` agree.

import std/[algorithm, sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro as krewRecipe
import ../../interfaces/krew/repro as krewInterface

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "krew source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("krewSource")
    check spec.url ==
      "https://github.com/kubernetes-sigs/krew/archive/refs/tags/v0.5.0.tar.gz"
    check spec.hashHex ==
      "2a9a751d63f67dfc21998774ec9cccf19aa5f1a22596f43226e211578f9f6469"
    check spec.hashHex == KrewSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("krewSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "krewSource"
    check artifacts[0].artifactName == "krew"
    check artifacts[0].kind == dakExecutable

  test "declares go, and git for run time":
    # `go.mod` declares `go 1.25`, a minimum toolchain. cgo is off, so no C
    # compiler is involved; a competing driver here would make the
    # from-source-go convention decline the recipe. The list also carries
    # the tools the fetch step runs, which the constructor adds.
    let deps = registeredNativeBuildDeps("krewSource")
    check "go >=1.25" in deps
    for dep in deps:
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)
    # `krew install` and `krew update` clone the plugin index with `git`.
    check registeredRuntimeDeps("krewSource") == @["git"]

  test "stamps the release the way upstream's build does":
    # Without the stamps `krew version` reports `unknown` for both; upstream
    # stamps the commit's seven-character short form.
    check KrewCommit.len == 40
    check KrewLdflags == "-s -w" &
      " -X sigs.k8s.io/krew/internal/version.gitCommit=8a4a6ff" &
      " -X sigs.k8s.io/krew/internal/version.gitTag=v0.5.0"
    check KrewLdflags.contains("gitCommit=" & KrewCommit[0 ..< 7])

suite "krew interface":
  test "the Nix realization is the pinned nixpkgs attribute":
    let pkg = packageNamed("krew")
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#krew"
    check pkg.nixProvisioning[0].executablePath == "bin/krew"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "the release archives are the version the source recipe builds":
    # An alternative realization of one package, not a second package.
    let slices = packageNamed("krew").tarballProvisioning
    check slices.mapIt(it.cpu).sorted == @["aarch64", "x86_64"]
    for slice in slices:
      let arch = if slice.cpu == "x86_64": "amd64" else: "arm64"
      check slice.url ==
        "https://github.com/kubernetes-sigs/krew/releases/download/v" &
        KrewVersion & "/krew-linux_" & arch & ".tar.gz"
      let expectedSha256 =
        if slice.cpu == "x86_64":
          "5d5a221fffdf331d1c5c68d9917530ecd102e0def5b5a6d62eeed1c404efb28a"
        else:
          "ab7a98b992424e76b6c162f8b67fb76c4b1e243598aa2807bdf226752f964548"
      check slice.sha256 == expectedSha256
      check slice.os == "linux"
      check slice.archiveType == "tar.gz"
      # The executable is named for its platform and sits at the archive's
      # top level, beside `LICENSE`.
      check slice.stripComponents == 0
      check slice.executablePath == "krew-linux_" & arch
      # The file's own name is what lands on PATH; the alias makes the
      # command `krew`, as the source build and the Nix arm name it.
      check slice.executableAlias == "krew"
      check slice.packageId == "krew@" & KrewVersion
      check slice.detail.version == KrewVersion
      check slice.lockIdentity == "tarball:krew@" & KrewVersion &
        ":linux-" & slice.cpu & ":sha256:" & slice.sha256
