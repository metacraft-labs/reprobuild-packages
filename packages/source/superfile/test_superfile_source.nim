## The `superfile` from-source recipe.
##
## Three facts here cannot be derived from one another: the commit the
## release tag names, the digest of that commit's `git archive`, and the
## command name (`spf`, not the module's `superfile`). Each is read back
## below, and the source side is checked against the release-archive arm
## so the two realizations cannot drift apart.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../../interfaces/superfile/repro as superfileInterface
import ./repro

proc canonical(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "superfile")
  doAssert hits.len == 1
  hits[0]

suite "superfile source recipe":
  test "pins a commit and the digest of its git archive":
    let spec = registeredFetchSpec("superfileSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/yorukot/superfile"
    check spec.gitRevision == "0352cc5a6637aa24c7a940018044e0a1a11992b1"
    check spec.gitRevision.len == 40
    check spec.gitRevision.allIt(it in HexDigits)
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "cc63e3a7d160836f00c22aee43ead2dacc50a856173251f84a9b5db0803700a2"
    # A `git archive` has no top-level directory to strip.
    check spec.extractStrip == 0

  test "publishes the spf command":
    let artifacts = registeredArtifacts("superfileSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "superfileSource"
    check artifacts[0].artifactName == "spf"
    check artifacts[0].kind == dakExecutable

  test "declares go and no other build driver":
    let deps = registeredAuthoredNativeBuildDeps("superfileSource")
    check deps == @["go >=1.26"]
    for dep in registeredNativeBuildDeps("superfileSource"):
      for absent in ["cargo", "cmake", "meson", "gcc"]:
        check not dep.startsWith(absent)

suite "superfile realizations agree":
  test "the release-archive arm publishes the same command":
    let pkg = canonical()
    check pkg.tarballProvisioning.len == 1
    check pkg.tarballProvisioning[0].executablePath == "spf"
    check pkg.tarballProvisioning[0].stripComponents == 3

  test "the source recipe realizes the version the arm pins":
    let pkg = canonical()
    check pkg.tarballProvisioning[0].packageId == "superfile@" & SuperfileVersion
    check pkg.tarballProvisioning[0].url.contains("/v" & SuperfileVersion & "/")
    let versions = registeredVersions("superfileSource")
    check versions.len == 1
    check versions[0].version == SuperfileVersion
