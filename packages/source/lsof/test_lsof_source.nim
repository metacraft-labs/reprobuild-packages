## The `lsof` from-source recipe.
##
## What these cases guard: the pinned release archive, that the recipe
## installs the command alone (no `liblsof`) and links no library that
## configure would otherwise pick up from the build machine, and that the
## man page is assembled without `soelim`.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "lsofSource dependency contract":
  test "pins the upstream 4.99.7 release source distribution":
    let versions = registeredVersions("lsofSource")
    check versions.len == 1
    check versions[0].version == LsofVersion
    check versions[0].sourceRevision == "4.99.7"
    check versions[0].sourceUrl == LsofSourceUrl
    check versions[0].sourceRepository ==
      "https://github.com/lsof-org/lsof.git"

    let fetch = registeredFetchSpec("lsofSource")
    check fetch.kind == dfkTarball
    check fetch.url == LsofSourceUrl
    check fetch.url.endsWith("/4.99.7/lsof-4.99.7.tar.gz")
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex == LsofSourceSha256
    check fetch.extractStrip == 1

  test "exports the lsof command and nothing else":
    let artifacts = registeredArtifacts("lsofSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "lsof"
    check artifacts[0].kind == dakExecutable
    check "--disable-liblsof" in LsofConfigureOptions

  test "links no library, and pins the ones configure would detect":
    check registeredBuildDeps("lsofSource").len == 0
    check registeredRuntimeDeps("lsofSource").len == 0
    for flag in ["--without-libtirpc", "--without-selinux"]:
      check flag in LsofConfigureOptions

  test "configure tools are build-machine dependencies only":
    let authored = registeredAuthoredNativeBuildDeps("lsofSource")
    for tool in ["awk", "cmp", "diff", "sed", "grep"]:
      check tool in authored
    let nativeDeps = registeredNativeBuildDeps("lsofSource")
    for tool in ["gcc", "make", "sh", "curl", "sha256sum", "tar", "gzip",
                 "mv", "cp", "patchelf"]:
      check nativeDeps.anyIt(it.startsWith(tool))

  test "assembles the man page without groff":
    let nativeDeps = registeredNativeBuildDeps("lsofSource")
    for absent in ["groff", "soelim", "mandoc", "autoconf", "automake",
                   "autoreconf", "libtool", "perl"]:
      check not nativeDeps.anyIt(it.startsWith(absent))
    # The replacement reads `Lsof.8` from the build directory, where
    # configure links it, and replaces make's output in one rename.
    check LsofManPageCommand.startsWith("awk ")
    check LsofManPageCommand.contains("Lsof.8 > lsof.man.tmp")
    check LsofManPageCommand.endsWith("mv lsof.man.tmp lsof.man")
    check "exit 1" in LsofManPageCommand

  test "keeps the build host out of lsof -v":
    check LsofSourceDateEpoch.len > 0
