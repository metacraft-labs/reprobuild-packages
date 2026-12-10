## The `kopia` from-source recipe and the interface it realizes.
##
## Pins what a version bump has to keep consistent: the tag archive and its
## digest, the version stamp the release build passes, the Go floor from
## `go.mod`, the one command, and agreement with `packages/interfaces/kopia`
## on both the command and the version.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ../../interfaces/kopia/repro as kopiaInterface
import ./repro as kopiaRecipe

proc interfaceDef(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "kopia")
  doAssert hits.len == 1, "expected one kopia interface, found " & $hits.len
  hits[0]

suite "kopia source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("kopiaSource")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://github.com/kopia/kopia/archive/refs/tags/v0.23.1.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "0009ca0b2249a7042f779e722e87f8d8c12262117b308db522f7c8d46720a22e"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "records the tag and the repository for update-source":
    let versions = registeredVersions("kopiaSource")
    check versions.len == 1
    check versions[0].version == KopiaVersion
    check versions[0].sourceRevision == "v" & KopiaVersion
    check versions[0].sourceUrl == registeredFetchSpec("kopiaSource").url
    check versions[0].sourceRepository == "https://github.com/kopia/kopia.git"

  test "stamps the version the way upstream's release build does":
    # Without the `-X` values `kopia --version` reports `v0-unofficial`:
    # a tag archive carries no module build information.
    check KopiaLdflags.contains(
      "-X github.com/kopia/kopia/repo.BuildVersion=0.23.1")
    check KopiaLdflags.contains(
      "-X github.com/kopia/kopia/repo.BuildInfo=" & KopiaCommit)
    check KopiaCommit.len == 40

  test "leaves the update-notice repository unset":
    # A non-empty `BuildGitHubRepo` turns on kopia's notice of newer
    # releases, which points away from the pinned version.
    check "BuildGitHubRepo" notin KopiaLdflags
    # The flags are passed to the Go build as one double-quoted shell word.
    check '"' notin KopiaLdflags and '\'' notin KopiaLdflags

  test "publishes the single command":
    let artifacts = registeredArtifacts("kopiaSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "kopiaSource"
    check artifacts[0].artifactName == "kopia"
    check artifacts[0].kind == dakExecutable

  test "declares go at the toolchain floor and no C toolchain":
    # `go.mod` says `toolchain go1.25.11`: an older Go would download that
    # one and build with it. cgo is off, so a C compiler here would be an
    # undeclared dependency acquired by accident. (The constructor adds the
    # fetch's own tools, `curl`, `tar` and the rest.)
    let deps = registeredNativeBuildDeps("kopiaSource")
    check deps.filterIt(it.startsWith("go")) == @["go >=1.25.11"]
    for absent in ["gcc", "clang", "zig", "cargo", "rustc", "cmake", "meson"]:
      check not deps.anyIt(it.startsWith(absent))

suite "kopia interface":
  test "publishes the command the recipe builds":
    let iface = interfaceDef()
    var commands: seq[string]
    for slice in iface.nixProvisioning:
      commands.add(slice.executablePath.extractFilename)
    for slice in iface.tarballProvisioning:
      commands.add(slice.executablePath.extractFilename)
    check commands.deduplicate() == @["kopia"]

  test "the Linux x86_64 archive is the release the recipe builds":
    let slices = interfaceDef().tarballProvisioning.filterIt(
      it.os == "linux" and it.cpu == "x86_64")
    check slices.len == 1
    let slice = slices[0]
    check slice.detail.version == KopiaVersion
    check slice.url ==
      "https://github.com/kopia/kopia/releases/download/v0.23.1/" &
      "kopia-0.23.1-linux-x64.tar.gz"
    # The digest upstream's `checksums.txt` publishes for the archive.
    check slice.sha256 ==
      "416d0f84a3dbb321a8b2d8f0997b1a0a6e915babe79ee76fa6e4d2bd1e1c5178"
    check slice.archiveType == "tar.gz"
    # `kopia-0.23.1-linux-x64/kopia` in the archive.
    check slice.stripComponents == 1
    check slice.executablePath == "kopia"
    check slice.lockIdentity.endsWith(":sha256:" & slice.sha256)
