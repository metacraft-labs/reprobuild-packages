## Contract tests for the lbzip2 source recipe.
##
## They check the release pin, the gnulib source fix, the configure flags
## and the commands the recipe publishes. They do not replace a real
## from-source build.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

suite "lbzip2Source source recipe":
  test "pins the 2.5 dist tarball, never the expired upstream host":
    let versions = registeredVersions("lbzip2Source")
    check versions.len == 1
    check versions[0].version == Lbzip2Version
    check versions[0].sourceRevision == "v2.5"
    check versions[0].sourceUrl == Lbzip2SourceUrl
    check versions[0].sourceRepository == "https://github.com/kjn/lbzip2"

    let fetch = registeredFetchSpec("lbzip2Source")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://deb.debian.org/debian/pool/main/l/lbzip2/lbzip2_2.5.orig.tar.bz2"
    check "lbzip2.org" notin fetch.url
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "eec4ff08376090494fa3710649b73e5412c3687b4b9b758c93f73aa7be27555b"
    check fetch.extractStrip == 1

  test "builds from the shipped configure without regenerating it":
    let nativeDeps = registeredAuthoredNativeBuildDeps("lbzip2Source")
    for tool in ["gcc >=11", "make >=4", "bzip2", "sed", "grep", "ln"]:
      check tool in nativeDeps
    for tool in ["autoconf", "automake", "gnulib", "perl"]:
      check not nativeDeps.anyIt(it.startsWith(tool))
    check registeredBuildDeps("lbzip2Source").len == 0
    check registeredRuntimeDeps("lbzip2Source").len == 0

  test "fixes gnulib's fseterr for glibc 2.28 and later before configure":
    resetBuildActionRegistry()
    buildLbzip2SourcePackage()
    let script = configureAction().argValues("argv")[2]
    check Lbzip2FseterrFix in script
    check script.find(Lbzip2FseterrFix) < script.find("../src/configure ")
    check "#if defined _IO_EOF_SEEN || defined _IO_ftrylockfile" in
      Lbzip2FseterrFix
    check "autoreconf" notin script
    check script.endsWith("../src/configure --prefix=/usr " &
      Lbzip2ConfigureOptions.join(" ") & " && : > .repro-configure.stamp")

  test "publishes lbzip2 and its two mode links":
    let artifacts = registeredArtifacts("lbzip2Source")
    check artifacts.mapIt(it.artifactName) == @Lbzip2Commands
    for artifact in artifacts:
      check artifact.packageName == "lbzip2Source"
      check artifact.kind == dakExecutable
