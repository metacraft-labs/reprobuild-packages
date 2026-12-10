## The `syncthing` from-source recipe, and the release-archive interface it
## is an alternative realization of.
##
## What the recipe pins (upstream's source tarball, the command, the Go
## floor `go.mod` sets, the stamps `build.go` would compute) is read back
## below, and the interface's archive arms are held to the same release:
## a bump that moved one realization and not the other would still compile.

import std/[sets, strutils, unittest]

import repro_project_dsl
import ./repro
import "../../interfaces/syncthing/repro" as syncthingInterface

const ReleaseBase = "https://github.com/syncthing/syncthing/releases/download/v" &
  SyncthingVersion & "/"

proc interfaceArms(name: string): seq[TarballProvisioningDef] =
  for pkg in registeredPackages():
    if pkg.packageName == name:
      result.add(pkg.tarballProvisioning)

suite "syncthing source recipe":
  test "pins upstream's release source tarball":
    let spec = registeredFetchSpec("syncthingSource")
    check spec.url == ReleaseBase & "syncthing-source-v" & SyncthingVersion &
      ".tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == SyncthingSourceSha256
    # The tarball's tree sits under one `syncthing/` directory.
    check spec.extractStrip == 1
    let versions = registeredVersions("syncthingSource")
    check versions.len == 1
    check versions[0].version == SyncthingVersion
    check versions[0].sourceRevision == "v" & SyncthingVersion

  test "publishes the single command":
    let artifacts = registeredArtifacts("syncthingSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "syncthingSource"
    check artifacts[0].artifactName == "syncthing"
    check artifacts[0].kind == dakExecutable

  test "declares the Go go.mod asks for, and nothing else":
    # cgo is off, so a C compiler here would be a dependency the build
    # does not have; `go.mod`'s `go` line is a minimum toolchain.
    check registeredAuthoredNativeBuildDeps("syncthingSource") ==
      @["go >=" & SyncthingGoMinimum]

  test "builds the GUI-carrying command with upgrades off":
    check SyncthingMainPackage == "./cmd/syncthing"
    check SyncthingTags == @["noupgrade"]

  test "stamps the release, not the build host or its clock":
    let pkg = "github.com/syncthing/syncthing/lib/build."
    check SyncthingLdflags.startsWith("-w -buildid= ")
    check ("-X " & pkg & "Version=v" & SyncthingVersion) in SyncthingLdflags
    check ("-X " & pkg & "Stamp=" & SyncthingReleaseStamp) in SyncthingLdflags
    check ("-X " & pkg & "User=reprobuild") in SyncthingLdflags
    check ("-X " & pkg & "Host=reprobuild") in SyncthingLdflags
    # `build.go` lists the build tags in the same stamp.
    check ("-X " & pkg & "Tags=" & SyncthingTags.join(",")) in SyncthingLdflags

suite "syncthing interface":
  test "every archive arm is the release the source recipe builds":
    let arms = interfaceArms("syncthing")
    check arms.len == 6
    for arm in arms:
      checkpoint(arm.os & "-" & arm.cpu & ": " & arm.url)
      check arm.url.startsWith(ReleaseBase & "syncthing-")
      check ("-v" & SyncthingVersion & ".") in arm.url
      check arm.detail.version == SyncthingVersion
      check arm.packageId == "syncthing@" & SyncthingVersion
      check arm.sha256.len == 64
      check arm.lockIdentity == "tarball:syncthing@" & SyncthingVersion &
        ":" & arm.os & "-" & arm.cpu & ":sha256:" & arm.sha256

  test "one arm per platform, each with the command under one directory":
    var seen = initHashSet[string]()
    for arm in interfaceArms("syncthing"):
      checkpoint(arm.url)
      check arm.cpu in ["x86_64", "aarch64"]
      check arm.os in ["linux", "macos", "windows"]
      check (arm.os & "-" & arm.cpu) notin seen
      seen.incl(arm.os & "-" & arm.cpu)
      check arm.stripComponents == 1
      check arm.archiveType == (if arm.os == "linux": "tar.gz" else: "zip")
      check arm.executablePath ==
        (if arm.os == "windows": "syncthing.exe" else: "syncthing")
    check seen.len == 6
