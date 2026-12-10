## The `caddy` from-source recipe, and the release-archive interface it is
## an alternative realization of.
##
## What the recipe pins (upstream's source tarball, which has no top-level
## directory, the command, the Go floor `go.mod` sets, upstream's build
## tags and the version stamp) is read back below, and the interface's
## archive arms are held to the same release.

import std/[sets, strutils, unittest]

import repro_project_dsl
import ./repro
import "../../interfaces/caddy/repro" as caddyInterface

const ReleaseBase = "https://github.com/caddyserver/caddy/releases/download/v" &
  CaddyVersion & "/caddy_" & CaddyVersion & "_"

proc interfaceArms(name: string): seq[TarballProvisioningDef] =
  for pkg in registeredPackages():
    if pkg.packageName == name:
      result.add(pkg.tarballProvisioning)

suite "caddy source recipe":
  test "pins upstream's release source tarball":
    let spec = registeredFetchSpec("caddySource")
    check spec.url == ReleaseBase & "src.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == CaddySourceSha256
    check CaddySourceSha512.len == 128
    # GoReleaser's source archive has no top-level directory; the default
    # strip of 1 would drop `go.mod` and keep only the subdirectories.
    check spec.extractStrip == 0
    let versions = registeredVersions("caddySource")
    check versions.len == 1
    check versions[0].version == CaddyVersion
    check versions[0].sourceRevision == "v" & CaddyVersion

  test "publishes the single command":
    let artifacts = registeredArtifacts("caddySource")
    check artifacts.len == 1
    check artifacts[0].packageName == "caddySource"
    check artifacts[0].artifactName == "caddy"
    check artifacts[0].kind == dakExecutable

  test "declares the Go go.mod asks for, and nothing else":
    check registeredAuthoredNativeBuildDeps("caddySource") ==
      @["go >=" & CaddyGoMinimum]

  test "builds the standard distribution with upstream's tags":
    check CaddyMainPackage == "./cmd/caddy"
    check CaddyTags == @["nobadger", "nomysql", "nopgx"]

  test "stamps the release through the packagers' variable":
    # Built as the main module, Go's build information would say
    # `(devel)`; `CustomVersion` is what `caddy version` reports instead.
    check CaddyLdflags ==
      "-s -w -X github.com/caddyserver/caddy/v2.CustomVersion=v" & CaddyVersion

suite "caddy interface":
  test "every archive arm is the release the source recipe builds":
    let arms = interfaceArms("caddy")
    check arms.len == 6
    for arm in arms:
      checkpoint(arm.os & "-" & arm.cpu & ": " & arm.url)
      check arm.url.startsWith(ReleaseBase)
      check arm.detail.version == CaddyVersion
      check arm.packageId == "caddy@" & CaddyVersion
      check arm.sha256.len == 64
      check arm.lockIdentity == "tarball:caddy@" & CaddyVersion &
        ":" & arm.os & "-" & arm.cpu & ":sha256:" & arm.sha256

  test "one arm per platform, each with the command at the archive root":
    var seen = initHashSet[string]()
    for arm in interfaceArms("caddy"):
      checkpoint(arm.url)
      check arm.cpu in ["x86_64", "aarch64"]
      check arm.os in ["linux", "macos", "windows"]
      check (arm.os & "-" & arm.cpu) notin seen
      seen.incl(arm.os & "-" & arm.cpu)
      check arm.stripComponents == 0
      check arm.archiveType == (if arm.os == "windows": "zip" else: "tar.gz")
      check arm.executablePath ==
        (if arm.os == "windows": "caddy.exe" else: "caddy")
    check seen.len == 6
