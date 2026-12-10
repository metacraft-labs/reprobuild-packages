## The `resticprofile` from-source recipe, its `selfUpdate` option, and the
## interface it realizes.
##
## Pins what a version bump has to keep consistent: the tag archive and its
## digest, the version stamp, the Go floor from `go.mod`, the one command,
## the build tag behind the option and its default, and agreement with
## `packages/interfaces/resticprofile` on the command, the version and the
## build without `self-update`.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ../../interfaces/resticprofile/repro as resticprofileInterface
import ./repro as resticprofileRecipe

proc interfaceDef(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "resticprofile")
  doAssert hits.len == 1, "expected one resticprofile interface, found " &
    $hits.len
  hits[0]

suite "resticprofile source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("resticprofileSource")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://github.com/creativeprojects/resticprofile/archive/refs/tags/" &
      "v0.35.0.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "890e768a98948a85f5f7594a666784159209423f3688bf87b3f9c103b3c735f7"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "records the tag and the repository for update-source":
    let versions = registeredVersions("resticprofileSource")
    check versions.len == 1
    check versions[0].version == ResticprofileVersion
    check versions[0].sourceRevision == "v" & ResticprofileVersion
    check versions[0].sourceUrl ==
      registeredFetchSpec("resticprofileSource").url
    check versions[0].sourceRepository ==
      "https://github.com/creativeprojects/resticprofile.git"

  test "stamps the release version over the source's -dev one":
    check ResticprofileLdflags.contains("-X main.version=0.35.0")
    check ResticprofileLdflags.contains(
      "-X main.commit=" & ResticprofileCommit)
    check ResticprofileCommit.len == 40
    # No build date: it would make every build's bytes different.
    check not ResticprofileLdflags.contains("main.date")
    # The flags are passed to the Go build as one double-quoted shell word.
    check '"' notin ResticprofileLdflags and '\'' notin ResticprofileLdflags

  test "publishes the single command":
    let artifacts = registeredArtifacts("resticprofileSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "resticprofileSource"
    check artifacts[0].artifactName == "resticprofile"
    check artifacts[0].kind == dakExecutable

  test "declares go at the module's floor and no C toolchain":
    # cgo is off, so a C compiler here would be an undeclared dependency
    # acquired by accident. (The constructor adds the fetch's own tools,
    # `curl`, `tar` and the rest.)
    let deps = registeredNativeBuildDeps("resticprofileSource")
    check deps.filterIt(it.startsWith("go")) == @["go >=1.27.3"]
    for absent in ["gcc", "clang", "zig", "cargo", "rustc", "cmake", "meson"]:
      check not deps.anyIt(it.startsWith(absent))

suite "resticprofile selfUpdate option":
  test "is registered and off by default":
    check ResticprofileSelfUpdateConfigKey in registeredConfigKeys()
    check readConfigurable[bool](ResticprofileSelfUpdateConfigKey) == false
    check not resticprofileSelfUpdateRequested()

  test "off builds with no_self_update, on builds upstream's default":
    check resticprofileBuildTags(selfUpdate = false) == @["no_self_update"]
    check resticprofileBuildTags(selfUpdate = true).len == 0

  test "overriding the configurable drops the tag":
    setConfigurable[bool](ResticprofileSelfUpdateConfigKey, true)
    try:
      check resticprofileSelfUpdateRequested()
      check resticprofileBuildTags(resticprofileSelfUpdateRequested()).len == 0
    finally:
      resetConfigurable(ResticprofileSelfUpdateConfigKey)
    check not resticprofileSelfUpdateRequested()

suite "resticprofile interface":
  test "publishes the command the recipe builds":
    let iface = interfaceDef()
    var commands: seq[string]
    for slice in iface.nixProvisioning:
      commands.add(slice.executablePath.extractFilename)
    for slice in iface.tarballProvisioning:
      commands.add(slice.executablePath.extractFilename)
    check commands.deduplicate() == @["resticprofile"]

  test "the Linux x86_64 archive is the recipe's default build":
    let slices = interfaceDef().tarballProvisioning.filterIt(
      it.os == "linux" and it.cpu == "x86_64")
    check slices.len == 1
    let slice = slices[0]
    check slice.detail.version == ResticprofileVersion
    # The release's build without `self-update`, which is what the recipe
    # builds unless `selfUpdate` is on.
    check slice.url ==
      "https://github.com/creativeprojects/resticprofile/releases/download/" &
      "v0.35.0/resticprofile_no_self_update_0.35.0_linux_amd64.tar.gz"
    # The digest upstream's `checksums.txt` publishes for the archive.
    check slice.sha256 ==
      "26d56039d33cd7ae3e8b7c56e5ef39a4b43d6848b36c7603261bf609ac34208e"
    check slice.archiveType == "tar.gz"
    # `resticprofile` sits at the archive's root.
    check slice.stripComponents == 0
    check slice.executablePath == "resticprofile"
    check slice.lockIdentity.endsWith(":sha256:" & slice.sha256)
