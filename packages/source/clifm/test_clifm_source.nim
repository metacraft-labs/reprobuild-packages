## The `clifm` from-source recipe.
##
## Pinned here: the commit the release tag names and the digest of its
## `git archive`, the Makefile and switches that build clifm without
## libmagic, and the libraries the link line names, each declared as a
## build and a runtime dependency against the catalog's own recipes.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../../interfaces/clifm/repro as clifmInterface
import ./repro

suite "clifm source recipe":
  test "pins a commit and the digest of its git archive":
    let spec = registeredFetchSpec("clifmSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/leo-arch/clifm"
    check spec.gitRevision == "b49648ddb368c8927406231d374390b7a9bb4a30"
    check spec.gitRevision.len == 40
    check spec.gitRevision.allIt(it in HexDigits)
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "5e29e9e9bba3f15b0779caab5299b34b3b8fefbd40f511cbc83c03e88c8dad62"
    check spec.extractStrip == 0

  test "states the version it builds":
    let versions = registeredVersions("clifmSource")
    check versions.len == 1
    check versions[0].version == ClifmVersion
    check registeredPackages().anyIt(it.packageName == "clifm")

  test "publishes the clifm command":
    let artifacts = registeredArtifacts("clifmSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "clifmSource"
    check artifacts[0].artifactName == "clifm"
    check artifacts[0].kind == dakExecutable

suite "clifm build configuration":
  test "builds upstream's GNU Makefile without libmagic":
    check ClifmMakefile == "misc/GNU/Makefile"
    check "_NO_MAGIC=1" in ClifmMakeSettings
    check "PREFIX=/usr" in ClifmMakeSettings
    let link = ClifmMakeSettings.filterIt(it.startsWith("LIBS_Linux="))
    check link.len == 1
    check "-lmagic" notin link[0]
    for lib in ["-lreadline", "-ltinfow", "-lacl", "-lattr", "-lcap"]:
      check lib in link[0].split({'=', ' '})

  test "every library on the link line is a declared dependency":
    let build = registeredBuildDeps("clifmSource")
    let runtime = registeredRuntimeDeps("clifmSource")
    for lib in ["readline", "ncurses", "libacl", "libattr", "libcap"]:
      check build.anyIt(it == lib or it.startsWith(lib & " "))
      check runtime.anyIt(it == lib or it.startsWith(lib & " "))
    check not build.anyIt(it.startsWith("file") or it.startsWith("libmagic"))

  test "declares make, the C compiler and uname, and nothing for configure":
    let deps = registeredAuthoredNativeBuildDeps("clifmSource")
    check "make" in deps
    check "uname" in deps
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["autoconf", "automake", "cmake", "meson", "pkg-config"]:
      check not deps.anyIt(it.startsWith(absent))
