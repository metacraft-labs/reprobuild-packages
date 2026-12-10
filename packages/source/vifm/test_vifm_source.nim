## The `vifm` from-source recipe.
##
## What is pinned here is what a bump could break without the recipe
## failing to compile: the release asset and its published digest, the
## configure options that keep optional host libraries out of the build,
## the help page the install leaves out, and the tools the autotools build
## runs, declared where the solver puts them on PATH.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../../interfaces/vifm/repro as vifmInterface
import ./repro

suite "vifm source recipe":
  test "pins the release asset and upstream's published digest":
    let spec = registeredFetchSpec("vifmSource")
    check spec.packageName == "vifmSource"
    check spec.url ==
      "https://github.com/vifm/vifm/releases/download/v0.14.5/vifm-0.14.5.tar.bz2"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "5de33fd6637ce91cdce162358ec393f6fe5e9734deb1833ea16776d619960422"
    check spec.extractStrip == 1

  test "states the version it fetches":
    let versions = registeredVersions("vifmSource")
    check versions.len == 1
    check versions[0].version == VifmVersion
    check registeredFetchSpec("vifmSource").url.contains("/v" & VifmVersion & "/")

  test "publishes vifm and the helper it runs from PATH":
    let artifacts = registeredArtifacts("vifmSource")
    check artifacts.mapIt(it.artifactName) == @["vifm", "vifm-pause"]
    for artifact in artifacts:
      check artifact.packageName == "vifmSource"
      check artifact.kind == dakExecutable

  test "the canonical identity exists":
    check registeredPackages().anyIt(it.packageName == "vifm")

suite "vifm build configuration":
  test "optional libraries are off by name, not by absence":
    for option in ["--without-libmagic", "--without-glib", "--without-X11",
                   "--disable-build-timestamp"]:
      check option in VifmConfigureOptions
    check not VifmConfigureOptions.anyIt(it.startsWith("--with-libmagic"))

  test "the groff-rendered help page is left out of the install":
    check VifmInstallMakeVars == @["nodist_pkgdata_DATA="]
    check not registeredNativeBuildDeps("vifmSource").anyIt(
      it.startsWith("groff") or it.startsWith("mandoc"))

  test "the help-tags script runs through the configured perl":
    check VifmSourcePatches.len == 1
    check "$(PERL) $(srcdir)/helpztags" in VifmSourcePatches[0]
    check "./src/src/Makefile.in" in VifmSourcePatches[0]

  test "the configure-time tools are authored native dependencies":
    let authored = registeredAuthoredNativeBuildDeps("vifmSource")
    for tool in ["awk", "cmp", "diff", "sed", "perl", "file", "make"]:
      check tool in authored
    check authored.anyIt(it.startsWith("gcc"))
    for tool in ["awk", "cmp", "diff", "perl"]:
      check tool notin registeredBuildDeps("vifmSource")
      check tool notin registeredRuntimeDeps("vifmSource")

  test "links and runs against the catalog ncurses":
    check registeredBuildDeps("vifmSource") == @["ncurses >=6.0"]
    check registeredRuntimeDeps("vifmSource") == @["ncurses >=6.0"]
