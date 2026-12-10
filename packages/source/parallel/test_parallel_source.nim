## Contract tests for the GNU parallel source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "parallelSource source recipe":
  test "pins the upstream 20261122 release tarball":
    let spec = registeredFetchSpec("parallelSource")
    check spec.kind == dfkTarball
    check spec.url == ParallelSourceUrl
    check spec.url ==
      "https://ftp.gnu.org/gnu/parallel/parallel-20261122.tar.bz2"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ParallelSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("parallelSource")
    check versions.len == 1
    check versions[0].version == ParallelVersion
    check versions[0].sourceRepository == ParallelSourceRepository

  test "declares the install-time Perl and bash and the runtime closure":
    check registeredAuthoredNativeBuildDeps("parallelSource") ==
      @ParallelNativeBuildDeps
    check registeredRuntimeDeps("parallelSource") == @ParallelRuntimeDeps

  test "needs no compiler and no documentation generator":
    # GNU parallel is Perl, and the tarball ships its generated manuals.
    let deps = registeredNativeBuildDeps("parallelSource")
    for absent in ["gcc", "clang", "pod2man", "texinfo", "autoconf"]:
      check not deps.anyIt(it.startsWith(absent))

  test "runs the release tarball's configure":
    resetBuildActionRegistry()
    buildParallelSourcePackage()
    var configures, makes = 0
    for action in registeredBuildActions():
      let argv = action.call.arguments.mapIt(it.encodedValue).join(" ")
      if argv.contains("/configure --prefix=/usr"):
        inc configures
      if action.call.packageName == "make":
        inc makes
    check configures == 1
    check makes == 2

  test "publishes the commands":
    let artifacts = registeredArtifacts("parallelSource")
    check artifacts.mapIt(it.artifactName) ==
      @["parallel", "parcat", "parsort", "niceload"]
    for artifact in artifacts:
      check artifact.kind == dakExecutable
