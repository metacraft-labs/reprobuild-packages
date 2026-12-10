## Contract tests for the GNU datamash source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc actionValues(): seq[string] =
  ## Every encoded argument value of the registered build actions, so a
  ## configure option can be found in the command line that carries it.
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.encodedValue.len > 0:
        for value in arg.encodedValue.split('\x1f'):
          result.add(value)

suite "datamashSource source recipe":
  test "pins the GNU 1.9 release tarball by upstream's published digest":
    let versions = registeredVersions("datamashSource")
    check versions.len == 1
    check versions[0].version == DatamashVersion
    check versions[0].sourceRevision == "v1.9"
    check versions[0].sourceUrl == DatamashSourceUrl
    check versions[0].sourceRepository == DatamashSourceRepository

    let spec = registeredFetchSpec("datamashSource")
    check spec.kind == dfkTarball
    check spec.url == "https://ftp.gnu.org/gnu/datamash/datamash-1.9.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "f382ebda03650dd679161f758f9c0a6cc9293213438d4a77a8eda325aacb87d2"
    check spec.extractStrip == 1

  test "declares its build tools and links no library":
    check registeredAuthoredNativeBuildDeps("datamashSource") ==
      @DatamashNativeBuildDeps
    # A gzip-compressed tarball: tar runs gzip, not xz.
    check "gzip" in DatamashNativeBuildDeps
    check "xz" notin DatamashNativeBuildDeps
    check registeredBuildDeps("datamashSource").len == 0
    check registeredRuntimeDeps("datamashSource").len == 0

  test "configures with gnulib's hashes and without NLS":
    resetBuildActionRegistry()
    buildDatamashSourcePackage()
    let values = actionValues()
    for option in DatamashConfigureOptions:
      check values.anyIt(it.contains(option))
    # The hash operations stay on gnulib's implementations, as Nixpkgs and
    # Spack build them; libcrypto would be a dependency this recipe does
    # not declare.
    check not values.anyIt(it.contains("--with-openssl"))
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake", "cargo"]

  test "installs the bash completion where bash-completion looks":
    # Upstream's default, share/datamash/bash-completion.d, is searched by
    # neither bash-completion nor `repro home apply`.
    resetBuildActionRegistry()
    buildDatamashSourcePackage()
    check actionValues().anyIt(it.contains(
      "--with-bash-completion-dir=/usr/share/bash-completion/completions"))
    check not actionValues().anyIt(it.contains("bash-completion.d"))

  test "publishes the datamash and decorate commands":
    let artifacts = registeredArtifacts("datamashSource")
    check artifacts.mapIt(it.artifactName) == @["datamash", "decorate"]
    for artifact in artifacts:
      check artifact.kind == dakExecutable
      check artifact.packageName == "datamashSource"
