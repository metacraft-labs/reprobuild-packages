## The `rclone` from-source recipe, and the release-archive interface it is
## an alternative realization of.
##
## What the recipe pins (upstream's source tarball, the command at the
## module root, the Go floor `go.mod` sets, the version stamp and the
## self-update tag) is read back below, and the interface's archive arms
## are held to the same release.

import std/[sets, strutils, unittest]

import repro_project_dsl
import ./repro
import "../../interfaces/rclone/repro" as rcloneInterface

const ReleaseBase = "https://github.com/rclone/rclone/releases/download/v" &
  RcloneVersion & "/rclone-v" & RcloneVersion

proc interfaceArms(name: string): seq[TarballProvisioningDef] =
  for pkg in registeredPackages():
    if pkg.packageName == name:
      result.add(pkg.tarballProvisioning)

suite "rclone source recipe":
  test "pins upstream's release source tarball":
    let spec = registeredFetchSpec("rcloneSource")
    check spec.url == ReleaseBase & ".tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == RcloneSourceSha256
    # The tarball's tree sits under one `rclone-v1.76.1/` directory.
    check spec.extractStrip == 1
    let versions = registeredVersions("rcloneSource")
    check versions.len == 1
    check versions[0].version == RcloneVersion
    check versions[0].sourceRevision == "v" & RcloneVersion

  test "publishes the single command":
    let artifacts = registeredArtifacts("rcloneSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "rcloneSource"
    check artifacts[0].artifactName == "rclone"
    check artifacts[0].kind == dakExecutable

  test "declares the Go go.mod asks for, and nothing else":
    # No C compiler: `cmount` (cgo and libfuse3) is not built.
    check registeredAuthoredNativeBuildDeps("rcloneSource") ==
      @["go >=" & RcloneGoMinimum]

  test "builds the module root with self-update off and no cgo mount":
    check RcloneMainPackage == "."
    check RcloneTags == @["noselfupdate"]
    check "cmount" notin RcloneTags

  test "stamps the release the way upstream's binaries report it":
    check RcloneLdflags ==
      "-s -w -X github.com/rclone/rclone/fs.Version=v" & RcloneVersion

suite "rclone interface":
  test "every archive arm is the release the source recipe builds":
    let arms = interfaceArms("rclone")
    check arms.len == 6
    for arm in arms:
      checkpoint(arm.os & "-" & arm.cpu & ": " & arm.url)
      check arm.url.startsWith(ReleaseBase & "-")
      check arm.url.endsWith(".zip")
      check arm.detail.version == RcloneVersion
      check arm.packageId == "rclone@" & RcloneVersion
      check arm.sha256.len == 64
      check arm.lockIdentity == "tarball:rclone@" & RcloneVersion &
        ":" & arm.os & "-" & arm.cpu & ":sha256:" & arm.sha256

  test "one arm per platform, each with the command under one directory":
    var seen = initHashSet[string]()
    for arm in interfaceArms("rclone"):
      checkpoint(arm.url)
      check arm.cpu in ["x86_64", "aarch64"]
      check arm.os in ["linux", "macos", "windows"]
      check (arm.os & "-" & arm.cpu) notin seen
      seen.incl(arm.os & "-" & arm.cpu)
      check arm.archiveType == "zip"
      check arm.stripComponents == 1
      check arm.executablePath ==
        (if arm.os == "windows": "rclone.exe" else: "rclone")
    check seen.len == 6
