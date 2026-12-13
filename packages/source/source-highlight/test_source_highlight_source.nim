## The `source-highlight` recipe: GNU Source-highlight 3.1.9 from the GNU
## release tarball, built with Autotools against the catalog's Boost.Regex.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ../source_recipe_paths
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

suite "source-highlight source recipe":
  test "pins the signed GNU release tarball":
    let spec = registeredFetchSpec("sourceHighlightSource")
    check spec.url ==
      "https://ftp.gnu.org/gnu/src-highlite/source-highlight-3.1.9.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "3a7fd28378cb5416f8de2c9e77196ec915145d44e30ff4e0ee8beb3fe6211c91"
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("sourceHighlightSource")
    check versions.len == 1
    check versions[0].version == SourceHighlightVersion

  test "links Boost.Regex from the catalog's boost":
    check registeredBuildDeps("sourceHighlightSource") == @["boost >=1.33.1"]
    resetBuildActionRegistry()
    buildSourceHighlightSourcePackage()
    let script = configureAction().argValues("argv")[2]
    # Configure takes Boost's headers and library directory from the
    # catalog Boost's install prefix and links -lboost_regex from there,
    # so a Boost on the environment's library path is not linked instead.
    check (" --with-boost=" & sourcePackageInstallPath("boost", "usr") &
      " ") in script
    check "--with-boost-regex=boost_regex" in script

  test "removes the throw specification C++17 rejects before configure":
    resetBuildActionRegistry()
    buildSourceHighlightSourcePackage()
    let script = configureAction().argValues("argv")[2]
    check script.startsWith("set -e; sed -i 's/ throw (IOException)//' " &
      "./src/lib/srchilite/fileutil.h ./src/lib/srchilite/fileutil.cc; ")
    check "sed" in registeredAuthoredNativeBuildDeps("sourceHighlightSource")
    check "sed" in configureAction().toolIdentityRefs

  test "keeps configure off a Boost installed on the build host":
    # Configure searches /usr, /usr/local, /opt and /opt/local for a Boost
    # only when it is given no prefix; it is given the catalog Boost's.
    resetBuildActionRegistry()
    buildSourceHighlightSourcePackage()
    let script = configureAction().argValues("argv")[2]
    let prefix = sourcePackageInstallPath("boost", "usr")
    check prefix.isAbsolute
    check prefix.endsWith("/usr")
    check script.count(" --with-boost=") == 1
    check (" --with-boost=" & prefix & " ") in script

  test "keeps the configure flags":
    resetBuildActionRegistry()
    buildSourceHighlightSourcePackage()
    check configureAction().argValues("argv")[2].endsWith(
      "../src/configure --prefix=/usr --disable-static " &
      "--with-boost=" & sourcePackageInstallPath("boost", "usr") & " " &
      "--with-boost-regex=boost_regex " &
      "--with-bash-completion=/usr/share/bash-completion/completions" &
      " && : > .repro-configure.stamp")

  test "declares the utilities libtool and config.status run":
    resetBuildActionRegistry()
    buildSourceHighlightSourcePackage()
    for tool in ["awk", "diff"]:
      check tool in registeredAuthoredNativeBuildDeps("sourceHighlightSource")
      check tool in configureAction().toolIdentityRefs

  test "publishes the library and the three programs":
    let artifacts = registeredArtifacts("sourceHighlightSource")
    let names = artifacts.mapIt(it.artifactName)
    check names.len == 4
    for name in ["libsourceHighlight", "source-highlight",
        "source-highlight-settings", "check-regexp"]:
      check name in names
    for artifact in artifacts:
      if artifact.artifactName == "libsourceHighlight":
        check artifact.kind == dakLibrary
      else:
        check artifact.kind == dakExecutable

  test "needs Boost and the C++ runtime at run time":
    check registeredRuntimeDeps("sourceHighlightSource") ==
      @["boost >=1.33.1", "gcc >=11"]
