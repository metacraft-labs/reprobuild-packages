## The `yj` from-source recipe: the pinned tag archive, the version stamp,
## the single command, and a Go-only build.

import std/[sequtils, unittest]

import repro_project_dsl
import ./repro
import "../../interfaces/yj/repro" as yjInterface

suite "yjSource dependency contract":
  test "pins the upstream 5.1.0 tag archive":
    let spec = registeredFetchSpec("yjSource")
    check spec.url ==
      "https://github.com/sclevine/yj/archive/refs/tags/v5.1.0.tar.gz"
    check spec.hashHex ==
      "9a3e9895181d1cbd436a1b02ccf47579afacd181c73f341e697a8fe74f74f99d"
    # The tag archive wraps its tree in `yj-5.1.0/`.
    check spec.extractStrip == 1
    check YjVersion == "5.1.0"

  test "records the version it realizes":
    let versions = registeredVersions("yjSource")
    check versions.len == 1
    check versions[0].version == YjVersion
    check versions[0].sourceRevision == "v" & YjVersion
    check versions[0].sourceUrl == registeredFetchSpec("yjSource").url

  test "publishes the single command":
    let artifacts = registeredArtifacts("yjSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "yjSource"
    check artifacts[0].artifactName == "yj"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    # cgo is off, so a C compiler here would be an undeclared dependency
    # the build does not use; a competing driver would make the
    # from-source-go convention decline the recipe.
    check registeredAuthoredNativeBuildDeps("yjSource") == @["go >=1.18"]
    check registeredBuildDeps("yjSource").len == 0
    check registeredRuntimeDeps("yjSource").len == 0

suite "yj interface":
  # The release binaries the interface realizes. Each slice spells its
  # version, platform and digest several times over (URL, `packageId`,
  # `cpu`/`os`, `lockIdentity`), all typed by hand; these cases hold them to
  # one another and to the version this recipe builds.
  const Published = [
    ("linux", "x86_64", "https://github.com/sclevine/yj/releases/download/v5.1.0/yj-linux-amd64",
     "raw"),
    ("linux", "aarch64", "https://github.com/sclevine/yj/releases/download/v5.1.0/yj-linux-arm64",
     "raw"),
    ("macos", "x86_64", "https://github.com/sclevine/yj/releases/download/v5.1.0/yj-macos-amd64",
     "raw"),
    ("macos", "aarch64", "https://github.com/sclevine/yj/releases/download/v5.1.0/yj-macos-arm64",
     "raw"),
    ("windows", "x86_64", "https://github.com/sclevine/yj/releases/download/v5.1.0/yj.exe",
     "raw"),
  ]

  test "one slice per published platform, and only those":
    discard yjInterface.yj
    let pkgs = registeredPackages().filterIt(it.packageName == "yj")
    check pkgs.len == 1
    let slices = pkgs[0].tarballProvisioning
    check slices.len == Published.len
    # Release slices only: the interface declares no Nix realization.
    check pkgs[0].nixProvisioning.len == 0
    for (os, cpu, url, archiveType) in Published:
      checkpoint(os & "-" & cpu)
      let hits = slices.filterIt(it.os == os and it.cpu == cpu)
      check hits.len == 1
      if hits.len == 1:
        let slice = hits[0]
        check slice.url == url
        check slice.archiveType == archiveType
        check slice.stripComponents == 0
        check slice.executablePath ==
          (if os == "windows": "yj.exe" else: "yj")
        check slice.packageId == "yj@" & YjVersion
        # The engine offers an arm with no `version` to unranged uses only.
        check slice.detail.version == YjVersion
        check slice.sha256.len == 64
        check slice.lockIdentity == "tarball:yj@" & YjVersion & ":" & os &
          "-" & cpu & ":sha256:" & slice.sha256
