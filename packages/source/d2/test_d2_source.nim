## The `d2` from-source recipe, and the release archives it stands beside.
##
## Pins the fetch, the published command, the toolchain floor and the
## release-build flags. A drift in the flags would make this recipe and the
## interface's release archives realize different programs, so one case
## holds them to upstream's own release build, and the second suite holds
## the archives to the version this recipe builds.

import std/[sequtils, sets, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import "../../interfaces/d2/repro" as d2InterfaceModule

proc interfaceD2(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "d2")
  doAssert hits.len == 1, "expected one d2 interface, found " & $hits.len
  hits[0]

suite "d2 source recipe":
  test "fetches the v0.11.0 tag archive":
    let spec = registeredFetchSpec("d2Source")
    check spec.url == D2ArchiveUrl
    check spec.url.endsWith("/d2lang/d2/archive/refs/tags/v0.11.0.tar.gz")
    check spec.hashHex == D2ArchiveSha256
    check spec.extractStrip == 1

  test "publishes the d2 command alone":
    let artifacts = registeredArtifacts("d2Source")
    check artifacts.len == 1
    check artifacts[0].artifactName == "d2"
    check artifacts[0].kind == dakExecutable

  test "needs Go at the go.mod floor and nothing else":
    # `cgo` is off, so no C compiler is involved.
    check registeredAuthoredNativeBuildDeps("d2Source") == @["go >=1.27.4"]

  test "realizes the version the release archives carry":
    check D2Version == "0.11.0"
    check D2Commit.len == 40

  test "builds with upstream's release flags":
    # `ci/release/_build.sh`: the d2release tag, a stripped binary, and the
    # version stamp `d2 --version` prints.
    check D2BuildTags == @["d2release"]
    check D2Ldflags.startsWith("-s -w ")
    check D2Ldflags.endsWith(
      "-X github.com/d2lang/d2/lib/version.Version=v" & D2Version)

suite "d2 release archives":
  # Upstream's archive names spell the platform `<os>-<arch>` with Go's
  # arch names; the slices' `os`/`cpu` are typed by hand beside them.
  const Base = "https://github.com/d2lang/d2/releases/download/v0.11.0/"
  const Published = [
    ("linux", "x86_64", "linux-amd64"),
    ("linux", "aarch64", "linux-arm64"),
    ("macos", "x86_64", "macos-amd64"),
    ("macos", "aarch64", "macos-arm64"),
    ("windows", "x86_64", "windows-amd64"),
    ("windows", "aarch64", "windows-arm64"),
  ]

  test "one tar.gz slice per published platform, at this recipe's version":
    let slices = interfaceD2().tarballProvisioning
    check slices.len == Published.len
    var seen = initHashSet[string]()
    for (os, cpu, upstream) in Published:
      checkpoint(os & "-" & cpu)
      let hits = slices.filterIt(it.os == os and it.cpu == cpu)
      check hits.len == 1
      if hits.len != 1:
        continue
      let slice = hits[0]
      check slice.url == Base & "d2-v" & D2Version & "-" & upstream & ".tar.gz"
      check slice.archiveType == "tar.gz"
      # Each archive holds `d2-v0.11.0/bin/d2`.
      check slice.stripComponents == 1
      check slice.executablePath ==
        (if os == "windows": "bin/d2.exe" else: "bin/d2")
      check slice.packageId == "d2@" & D2Version
      check slice.detail.version == D2Version
      check slice.sha256.len == 64
      check slice.sha256 notin seen
      seen.incl(slice.sha256)
      check slice.lockIdentity == "tarball:d2@" & D2Version & ":" & os & "-" &
        cpu & ":sha256:" & slice.sha256

  test "the Nix realization is nixpkgs' d2 at the canonical pin":
    let nix = interfaceD2().nixProvisioning
    check nix.len == 1
    if nix.len == 1:
      check nix[0].selector == "nixpkgs#d2"
      check nix[0].executablePath == "bin/d2"
      check nix[0].nixpkgsRev == CanonicalNixpkgsRev
