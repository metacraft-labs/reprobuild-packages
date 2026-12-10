## The `jd` from-source recipe: the pinned tag archive, the v2 command named
## by import path, and a Go-only build.

import std/[sequtils, unittest]

import repro_project_dsl
import ./repro
import "../../interfaces/jd/repro" as jdInterface

suite "jdSource dependency contract":
  test "pins the upstream 2.5.0 tag archive":
    let spec = registeredFetchSpec("jdSource")
    check spec.url ==
      "https://github.com/josephburnett/jd/archive/refs/tags/v2.5.0.tar.gz"
    check spec.hashHex ==
      "f4d141122ad91d1e7628e9cfee95ca183113e144872cce61f6d3d56449efa19b"
    # The tag archive wraps its tree in `jd-2.5.0/`.
    check spec.extractStrip == 1
    check JdVersion == "2.5.0"

  test "records the version it realizes":
    let versions = registeredVersions("jdSource")
    check versions.len == 1
    check versions[0].version == JdVersion
    check versions[0].sourceRevision == "v" & JdVersion
    check versions[0].sourceUrl == registeredFetchSpec("jdSource").url

  test "builds the maintained v2 command, not the deprecated root one":
    # The root module's `main.go` is the v1 command, which reports
    # `deprecated` as its version. `./v2/jd` would be refused as outside
    # the main module, so the v2 command is named by import path.
    check JdMainPackage == "github.com/josephburnett/jd/v2/jd"

  test "publishes the single command":
    let artifacts = registeredArtifacts("jdSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "jdSource"
    check artifacts[0].artifactName == "jd"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    # cgo is off, so a C compiler here would be an undeclared dependency
    # the build does not use; a competing driver would make the
    # from-source-go convention decline the recipe.
    check registeredAuthoredNativeBuildDeps("jdSource") == @["go >=1.24"]
    check registeredBuildDeps("jdSource").len == 0
    check registeredRuntimeDeps("jdSource").len == 0

suite "jd interface":
  # The release binaries the interface realizes. Each slice spells its
  # version, platform and digest several times over (URL, `packageId`,
  # `cpu`/`os`, `lockIdentity`), all typed by hand; these cases hold them to
  # one another and to the version this recipe builds.
  const Published = [
    ("linux", "x86_64", "https://github.com/josephburnett/jd/releases/download/v2.5.0/jd-amd64-linux",
     "raw"),
    ("linux", "aarch64", "https://github.com/josephburnett/jd/releases/download/v2.5.0/jd-arm64-linux",
     "raw"),
    ("macos", "x86_64", "https://github.com/josephburnett/jd/releases/download/v2.5.0/jd-amd64-darwin",
     "raw"),
    ("macos", "aarch64", "https://github.com/josephburnett/jd/releases/download/v2.5.0/jd-arm64-darwin",
     "raw"),
    ("windows", "x86_64", "https://github.com/josephburnett/jd/releases/download/v2.5.0/jd-amd64-windows.exe",
     "raw"),
    ("windows", "aarch64", "https://github.com/josephburnett/jd/releases/download/v2.5.0/jd-arm64-windows.exe",
     "raw"),
  ]

  test "one slice per published platform, and only those":
    discard jdInterface.jd
    let pkgs = registeredPackages().filterIt(it.packageName == "jd")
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
          (if os == "windows": "jd.exe" else: "jd")
        check slice.packageId == "jd@" & JdVersion
        # The engine offers an arm with no `version` to unranged uses only.
        check slice.detail.version == JdVersion
        check slice.sha256.len == 64
        check slice.lockIdentity == "tarball:jd@" & JdVersion & ":" & os &
          "-" & cpu & ":sha256:" & slice.sha256
