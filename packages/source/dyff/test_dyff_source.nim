## The `dyff` from-source recipe: the pinned tag archive, the version stamp,
## the single command, and a Go-only build.

import std/[sequtils, unittest]

import repro_project_dsl
import ./repro
import "../../interfaces/dyff/repro" as dyffInterface

suite "dyffSource dependency contract":
  test "pins the upstream 1.12.0 tag archive":
    let spec = registeredFetchSpec("dyffSource")
    check spec.url ==
      "https://github.com/homeport/dyff/archive/refs/tags/v1.12.0.tar.gz"
    check spec.hashHex ==
      "3edeb78b3166fc7ba4cdea1c9339eacbd57d768f27a77564adf58dc8819df75f"
    # The tag archive wraps its tree in `dyff-1.12.0/`.
    check spec.extractStrip == 1
    check DyffVersion == "1.12.0"

  test "records the version it realizes":
    let versions = registeredVersions("dyffSource")
    check versions.len == 1
    check versions[0].version == DyffVersion
    check versions[0].sourceRevision == "v" & DyffVersion
    check versions[0].sourceUrl == registeredFetchSpec("dyffSource").url

  test "publishes the single command":
    let artifacts = registeredArtifacts("dyffSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "dyffSource"
    check artifacts[0].artifactName == "dyff"
    check artifacts[0].kind == dakExecutable

  test "declares a go toolchain new enough for go.mod and nothing else":
    # `go.mod` says `go 1.25.0`, which older toolchains refuse to build.
    # cgo is off, so a C compiler here would be an undeclared dependency
    # the build does not use; a competing driver would make the
    # from-source-go convention decline the recipe.
    check registeredAuthoredNativeBuildDeps("dyffSource") == @["go >=1.25"]
    check registeredBuildDeps("dyffSource").len == 0
    check registeredRuntimeDeps("dyffSource").len == 0

suite "dyff interface":
  # The release archives the interface realizes. Each slice spells its
  # version, platform and digest several times over (URL, `packageId`,
  # `cpu`/`os`, `lockIdentity`), all typed by hand; these cases hold them to
  # one another and to the version this recipe builds.
  const Published = [
    ("linux", "x86_64", "https://github.com/homeport/dyff/releases/download/v1.12.0/dyff_1.12.0_linux_amd64.tar.gz",
     "tar.gz"),
    ("linux", "aarch64", "https://github.com/homeport/dyff/releases/download/v1.12.0/dyff_1.12.0_linux_arm64.tar.gz",
     "tar.gz"),
    ("macos", "x86_64", "https://github.com/homeport/dyff/releases/download/v1.12.0/dyff_1.12.0_darwin_amd64.tar.gz",
     "tar.gz"),
    ("macos", "aarch64", "https://github.com/homeport/dyff/releases/download/v1.12.0/dyff_1.12.0_darwin_arm64.tar.gz",
     "tar.gz"),
    ("windows", "x86_64", "https://github.com/homeport/dyff/releases/download/v1.12.0/dyff_1.12.0_windows_amd64.tar.gz",
     "tar.gz"),
    ("windows", "aarch64", "https://github.com/homeport/dyff/releases/download/v1.12.0/dyff_1.12.0_windows_arm64.tar.gz",
     "tar.gz"),
  ]

  test "one slice per published platform, and only those":
    discard dyffInterface.dyff
    let pkgs = registeredPackages().filterIt(it.packageName == "dyff")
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
          (if os == "windows": "dyff.exe" else: "dyff")
        check slice.packageId == "dyff@" & DyffVersion
        # The engine offers an arm with no `version` to unranged uses only.
        check slice.detail.version == DyffVersion
        check slice.sha256.len == 64
        check slice.lockIdentity == "tarball:dyff@" & DyffVersion & ":" & os &
          "-" & cpu & ":sha256:" & slice.sha256
