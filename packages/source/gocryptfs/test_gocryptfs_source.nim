## The `gocryptfs` source recipe, and its agreement with the release-archive
## realization of the same interface.
##
## Three things a bump could get wrong without the recipe failing to compile:
## the source asset and its digest, the build flags that keep the binaries
## free of cgo and OpenSSL, and the version stamps `-version` prints. The
## last case holds the two realizations of `gocryptfs` to the same release
## and the same command.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../../interfaces/gocryptfs/repro as gocryptfsInterface
import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name:
      if arg.encodedValue.len > 0:
        return arg.encodedValue.split('\x1f')
      return @[]

proc goBuildScript(): string =
  resetBuildActionRegistry()
  buildGocryptfsSourcePackage()
  for action in registeredBuildActions():
    if action.id.startsWith("go-build-"):
      let argv = action.argValues("argv")
      doAssert argv.len == 3 and argv[0] == "sh" and argv[1] == "-c",
        "the go build edge is one shell script"
      return argv[2]
  doAssert false, "no go build edge was registered"

suite "gocryptfs source recipe":
  test "pins the signed 2.7.0 source asset":
    let spec = registeredFetchSpec("gocryptfsSource")
    check spec.url ==
      "https://github.com/rfjakob/gocryptfs/releases/download/v2.7.0/gocryptfs_v2.7.0_src.tar.gz"
    check spec.hashHex ==
      "07814883fd67e5eda30c71f5570e265180cf9c4247a59cc2ac366f69aaebf3f5"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # `gocryptfs_v2.7.0_src/` wraps the tree; without the strip `go.mod`
    # would land a level too deep and the module would not be found.
    check spec.extractStrip == 1

    let versions = registeredVersions("gocryptfsSource")
    check versions.len == 1
    check versions[0].version == GocryptfsVersion
    check versions[0].sourceRevision == "v2.7.0"
    check versions[0].sourceUrl == spec.url
    check versions[0].sourceRepository == "https://github.com/rfjakob/gocryptfs"

  test "needs Go 1.26 and no C toolchain or library":
    # `go.mod` says `go 1.26.0`. A C compiler or OpenSSL here would mean the
    # cgo backend had come back without the recipe saying so.
    check registeredAuthoredNativeBuildDeps("gocryptfsSource") == @["go >=1.26"]
    check registeredBuildDeps("gocryptfsSource").len == 0
    check registeredRuntimeDeps("gocryptfsSource").len == 0

  test "publishes the two commands upstream installs":
    let artifacts = registeredArtifacts("gocryptfsSource")
    check artifacts.mapIt(it.artifactName) == @["gocryptfs", "gocryptfs-xray"]
    for artifact in artifacts:
      check artifact.packageName == "gocryptfsSource"
      check artifact.kind == dakExecutable
    check GocryptfsExtraBinaries == [("gocryptfs-xray", "./gocryptfs-xray")]

  test "builds pure Go without OpenSSL, stamped like the release":
    let script = goBuildScript()
    check "CGO_ENABLED=0" in script
    check "CGO_ENABLED=1" notin script
    check "-tags \"without_openssl\"" in script
    check "-X main.GitVersion=v2.7.0" in script
    check "-X main.GitVersionFuse=v2.12.1-0.20261018182834-2d50fff207d7" in
      script
    # A wall-clock date would make every build different bytes.
    check "-X main.BuildDate=2026-11-11" in script
    check script.count("go build ") == 2
    check "\"./gocryptfs-xray\"" in script

  test "realizes the release the archive interface fetches":
    # One package, two realizations: the archive slice and this recipe must
    # name the same release and the same command.
    let iface = registeredPackages().filterIt(it.packageName == "gocryptfs")
    check iface.len == 1
    let slices = iface[0].tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url == "https://github.com/rfjakob/gocryptfs/releases/download/v" &
      GocryptfsVersion & "/gocryptfs_v" & GocryptfsVersion &
      "_linux-static_amd64.tar.gz"
    check slice.sha256 ==
      "3e2e2a5270921e01bfbb46ebc39b614d0146d6961a28de4ba9cc5d43534b8dcf"
    check slice.archiveType == "tar.gz"
    # The archive has no top-level directory.
    check slice.stripComponents == 0
    check slice.packageId == "gocryptfs@" & GocryptfsVersion
    check slice.lockIdentity == "tarball:gocryptfs@" & GocryptfsVersion &
      ":linux-x86_64:sha256:" & slice.sha256
    check slice.executablePath == "gocryptfs"
    check slice.executablePath in
      registeredArtifacts("gocryptfsSource").mapIt(it.artifactName)
