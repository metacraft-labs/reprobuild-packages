## The `restic` from-source recipe, and the release-archive interface it is
## an alternative realization of.
##
## What the recipe pins (upstream's source tarball, the command, the Go
## floor `go.mod` sets, upstream's release tags minus self-update) is read
## back below, and the interface's one archive arm is held to the same
## release. Upstream's Linux and macOS builds are bare `.bz2` executables
## no archive realization takes, so this recipe is the catalog's only
## realization there.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro
import "../../interfaces/restic/repro" as resticInterface

const ReleaseBase = "https://github.com/restic/restic/releases/download/v" &
  ResticVersion & "/"

proc interfaceArms(name: string): seq[TarballProvisioningDef] =
  for pkg in registeredPackages():
    if pkg.packageName == name:
      result.add(pkg.tarballProvisioning)

suite "restic source recipe":
  test "pins upstream's release source tarball":
    let spec = registeredFetchSpec("resticSource")
    check spec.url == ReleaseBase & "restic-" & ResticVersion & ".tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ResticSourceSha256
    # The tarball's tree sits under one `restic-0.20.0/` directory.
    check spec.extractStrip == 1
    let versions = registeredVersions("resticSource")
    check versions.len == 1
    check versions[0].version == ResticVersion
    check versions[0].sourceRevision == "v" & ResticVersion

  test "publishes the single command":
    let artifacts = registeredArtifacts("resticSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "resticSource"
    check artifacts[0].artifactName == "restic"
    check artifacts[0].kind == dakExecutable

  test "declares the Go go.mod asks for, and nothing else":
    check registeredAuthoredNativeBuildDeps("resticSource") ==
      @["go >=" & ResticGoMinimum]

  test "builds upstream's release configuration without self-update":
    check ResticMainPackage == "./cmd/restic"
    check ResticTags == @["disable_grpc_modules"]
    check "selfupdate" notin ResticTags
    # The version is a constant in restic's source; nothing to stamp.
    check ResticLdflags == "-s -w"

suite "restic interface":
  test "the one archive arm is the release the source recipe builds":
    let arms = interfaceArms("restic")
    check arms.len == 1
    let arm = arms[0]
    check arm.url == ReleaseBase & "restic_" & ResticVersion &
      "_windows_amd64.zip"
    check arm.os == "windows"
    check arm.cpu == "x86_64"
    check arm.archiveType == "zip"
    check arm.stripComponents == 0
    check arm.detail.version == ResticVersion
    check arm.packageId == "restic@" & ResticVersion
    check arm.sha256.len == 64
    check arm.lockIdentity == "tarball:restic@" & ResticVersion &
      ":windows-x86_64:sha256:" & arm.sha256

  test "the versioned executable answers as restic":
    let arm = interfaceArms("restic")[0]
    check arm.executablePath == "restic_" & ResticVersion & "_windows_amd64.exe"
    check arm.executableAlias == "restic.exe"

  test "no arm claims a bare .bz2 executable":
    for arm in interfaceArms("restic"):
      check not arm.url.endsWith(".bz2")
