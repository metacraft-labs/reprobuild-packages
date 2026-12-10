## Contract test for the from-source ``gperfSource`` recipe: the pinned
## archive, the build tools and the exported executable.

import std/[unittest]

import repro_project_dsl

import ./repro

suite "gperfSource — from-source recipe contract":

  test "fetch spec pins the upstream tarball":
    let spec = registeredFetchSpec("gperfSource")
    check spec.packageName == "gperfSource"
    check spec.url == GperfUrl
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    check spec.hashAlg == dshaSha256
    check spec.hashHex == GperfSha256

  test "versions block records the release":
    let vs = registeredVersions("gperfSource")
    check vs.len == 1
    check vs[0].version == GperfVersion
    check vs[0].sourceRevision == "v" & GperfVersion
    check vs[0].sourceUrl == GperfUrl
    check vs[0].sourceRepository ==
      "https://git.savannah.gnu.org/git/gperf.git"

  test "declares the build tools":
    let deps = registeredNativeBuildDeps("gperfSource")
    check "make" in deps
    check "gcc >=11" in deps

  test "exports the gperf executable":
    let arts = registeredArtifacts("gperfSource")
    check arts.len == 1
    check arts[0].packageName == "gperfSource"
    check arts[0].artifactName == "gperf"
    check arts[0].kind == dakExecutable
