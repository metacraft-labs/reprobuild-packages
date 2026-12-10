## The `fq` from-source recipe: the pinned tag archive, the single command,
## and a Go-only build.

import std/[sequtils, unittest]

import repro_project_dsl
import ./repro
import "../../interfaces/fq/repro" as fqInterface

suite "fqSource dependency contract":
  test "pins the upstream 0.18.0 tag archive":
    let spec = registeredFetchSpec("fqSource")
    check spec.url ==
      "https://github.com/wader/fq/archive/refs/tags/v0.18.0.tar.gz"
    check spec.hashHex ==
      "2580de6fb21281a262f99f24d585a925cef71f158c2b24a34125e1b29bc612ef"
    # The tag archive wraps its tree in `fq-0.18.0/`; without the strip
    # `go.mod` lands a level too deep and the module is not found.
    check spec.extractStrip == 1
    check FqVersion == "0.18.0"

  test "records the version it realizes":
    let versions = registeredVersions("fqSource")
    check versions.len == 1
    check versions[0].version == FqVersion
    check versions[0].sourceRevision == "v" & FqVersion
    check versions[0].sourceUrl == registeredFetchSpec("fqSource").url

  test "publishes the single command":
    let artifacts = registeredArtifacts("fqSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "fqSource"
    check artifacts[0].artifactName == "fq"
    check artifacts[0].kind == dakExecutable

  test "declares a go toolchain new enough for go.mod and nothing else":
    # `go.mod` says `go 1.25.0`, which older toolchains refuse to build.
    # cgo is off, so a C compiler here would be an undeclared dependency
    # the build does not use; a competing driver would make the
    # from-source-go convention decline the recipe.
    let deps = registeredAuthoredNativeBuildDeps("fqSource")
    check deps == @["go >=1.25"]
    check registeredBuildDeps("fqSource").len == 0
    check registeredRuntimeDeps("fqSource").len == 0

suite "fq interface":
  # The release archives the interface realizes. Each slice spells its
  # version, platform and digest several times over (URL, `packageId`,
  # `cpu`/`os`, `lockIdentity`), all typed by hand; these cases hold them to
  # one another and to the version this recipe builds.
  const Published = [
    ("linux", "x86_64", "https://github.com/wader/fq/releases/download/v0.18.0/fq_0.18.0_linux_amd64.tar.gz",
     "tar.gz"),
    ("linux", "aarch64", "https://github.com/wader/fq/releases/download/v0.18.0/fq_0.18.0_linux_arm64.tar.gz",
     "tar.gz"),
    ("macos", "x86_64", "https://github.com/wader/fq/releases/download/v0.18.0/fq_0.18.0_macos_amd64.zip",
     "zip"),
    ("macos", "aarch64", "https://github.com/wader/fq/releases/download/v0.18.0/fq_0.18.0_macos_arm64.zip",
     "zip"),
    ("windows", "x86_64", "https://github.com/wader/fq/releases/download/v0.18.0/fq_0.18.0_windows_amd64.zip",
     "zip"),
    ("windows", "aarch64", "https://github.com/wader/fq/releases/download/v0.18.0/fq_0.18.0_windows_arm64.zip",
     "zip"),
  ]

  test "one slice per published platform, and only those":
    discard fqInterface.fq
    let pkgs = registeredPackages().filterIt(it.packageName == "fq")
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
          (if os == "windows": "fq.exe" else: "fq")
        check slice.packageId == "fq@" & FqVersion
        # The engine offers an arm with no `version` to unranged uses only.
        check slice.detail.version == FqVersion
        check slice.sha256.len == 64
        check slice.lockIdentity == "tarball:fq@" & FqVersion & ":" & os &
          "-" & cpu & ":sha256:" & slice.sha256
