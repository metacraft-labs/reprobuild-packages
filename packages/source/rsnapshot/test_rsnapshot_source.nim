## The `rsnapshot` from-source recipe and the interface it realizes.
##
## Pins what a version bump has to keep consistent: the release tarball and
## its digest, the two programs, the tools configure records, the fixed
## manual-page date, and agreement with `packages/interfaces/rsnapshot` on
## the command's name.

import std/[algorithm, os, sequtils, strutils, times, unittest]

import repro_project_dsl
import ../../interfaces/rsnapshot/repro as rsnapshotInterface
import ./repro as rsnapshotRecipe

proc interfaceDef(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "rsnapshot")
  doAssert hits.len == 1, "expected one rsnapshot interface, found " &
    $hits.len
  hits[0]

suite "rsnapshot source recipe":
  test "pins upstream's release tarball":
    let spec = registeredFetchSpec("rsnapshotSource")
    check spec.kind == dfkTarball
    check spec.url == "https://github.com/rsnapshot/rsnapshot/releases/" &
      "download/1.5.1/rsnapshot-1.5.1.tar.gz"
    check spec.hashAlg == dshaSha256
    # The digest upstream's Sigstore bundle records for the tarball.
    check spec.hashHex ==
      "8f6af8046ee6b0293b26389d08cb6950c7f7ddfffc1f74eefcb087bd49d44f62"
    # One `rsnapshot-1.5.1/` top directory over `configure`.
    check spec.extractStrip == 1

  test "records the tag and the repository for update-source":
    let versions = registeredVersions("rsnapshotSource")
    check versions.len == 1
    check versions[0].version == RsnapshotVersion
    # Upstream's tags carry no `v`.
    check versions[0].sourceRevision == "1.5.1"
    check versions[0].sourceUrl == registeredFetchSpec("rsnapshotSource").url
    check versions[0].sourceRepository ==
      "https://github.com/rsnapshot/rsnapshot.git"

  test "publishes both programs":
    let artifacts = registeredArtifacts("rsnapshotSource")
    check artifacts.len == 2
    check artifacts.allIt(it.packageName == "rsnapshotSource")
    check artifacts.allIt(it.kind == dakExecutable)
    check artifacts.mapIt(it.artifactName).sorted() ==
      @["rsnapshot", "rsnapshot-diff"]

  test "declares what configure requires and records":
    let deps = registeredNativeBuildDeps("rsnapshotSource")
    # configure stops without perl or rsync; make runs perl's pod2man.
    check "perl >=5.12" in deps
    check "rsync" in deps
    check "make" in deps
    # Nothing is compiled.
    for absent in ["gcc", "clang", "autoconf", "automake"]:
      check not deps.anyIt(it.startsWith(absent))

  test "runs on perl and rsync":
    let deps = registeredRuntimeDeps("rsnapshotSource")
    check deps == @["perl >=5.12", "rsync"]

  test "reads its configuration from /etc, as nixpkgs configures it":
    check RsnapshotConfigureOptions == @["--sysconfdir=/etc"]

  test "dates the manual pages by the tag commit":
    # pod2man otherwise dates them by the generated programs' mtime, which
    # is the build's.
    check RsnapshotSourceDateEpoch.parseInt.fromUnix.utc.format(
      "yyyy-MM-dd'T'HH:mm:ss") == "2025-01-27T01:30:47"

suite "rsnapshot interface":
  test "publishes the command the recipe builds":
    let iface = interfaceDef()
    var commands: seq[string]
    for slice in iface.nixProvisioning:
      commands.add(slice.executablePath.extractFilename)
    for slice in iface.tarballProvisioning:
      commands.add(slice.executablePath.extractFilename)
    check commands.deduplicate() == @["rsnapshot"]
    check "rsnapshot" in registeredArtifacts("rsnapshotSource").mapIt(
      it.artifactName)

  test "has no release-archive arm":
    # Upstream publishes source tarballs only.
    check interfaceDef().tarballProvisioning.len == 0
    check interfaceDef().nixProvisioning.len == 1
