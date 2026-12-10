## The `clifm` from-source recipe.
##
## Pinned here: the release tarball and its published digest, the Makefile and switches that build clifm without
## libmagic, and the libraries the link line names, each declared as a
## build and a runtime dependency against the catalog's own recipes.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../../interfaces/clifm/repro as clifmInterface
import ./repro

suite "clifm source recipe":
  test "pins the release tarball by its published digest":
    let spec = registeredFetchSpec("clifmSource")
    check spec.kind == dfkTarball
    check spec.url == "https://github.com/leo-arch/clifm/releases/download/" &
      "v1.29/clifm-1.29.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "dfdc0f339437345d9d5d8c2cb4bd43294c05821ebc8d5f0c9abfa4eec8f6c905"
    check spec.hashHex.len == 64
    check spec.hashHex.allIt(it in HexDigits)
    check spec.extractStrip == 1

  test "records the commit the release tag names":
    let versions = registeredVersions("clifmSource")
    check versions.len == 1
    check ClifmCommit == "b49648ddb368c8927406231d374390b7a9bb4a30"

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
