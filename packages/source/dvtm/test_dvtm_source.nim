## The `dvtm` recipe: the 0.15 release tarball, built by upstream's plain
## Makefile against the catalog's ncurses.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "dvtm source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("dvtmSource")
    check spec.url ==
      "https://www.brain-dump.org/projects/dvtm/dvtm-0.15.tar.gz"
    check spec.hashHex ==
      "8f2015c05e2ad82f12ae4cf12b363d34f527a4bbc8c369667f239e4542e1e510"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The tarball wraps its tree in `dvtm-0.15/`.
    check spec.extractStrip == 1
    let versions = registeredVersions("dvtmSource")
    check versions.len == 1
    check versions[0].version == DvtmVersion
    check spec.url.endsWith("/dvtm-" & DvtmVersion & ".tar.gz")

  test "publishes the dvtm command":
    let artifacts = registeredArtifacts("dvtmSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "dvtm"
    check artifacts[0].kind == dakExecutable

  test "keeps config.mk's flags and names the split terminfo library":
    check @DvtmMakeVars == @[
      "PREFIX=/usr", "CC=gcc", "LIBS=-lc -lutil -lncursesw -ltinfow"]
    # `config.mk` adds -std=c99, the feature-test macros and -DVERSION to
    # CFLAGS, and ${LIBS} to LDFLAGS, with `+=`; a command-line CFLAGS or
    # LDFLAGS would drop them.
    for value in DvtmMakeVars:
      check not value.startsWith("CFLAGS=")
      check not value.startsWith("CPPFLAGS=")
      check not value.startsWith("LDFLAGS=")

  test "declares ncurses for the build and tic for the install":
    let nativeDeps = registeredNativeBuildDeps("dvtmSource")
    for tool in ["make", "gcc >=11", "tic", "strip", "sed", "mkdir", "cp",
                 "chmod", "rm"]:
      check tool in nativeDeps
    check registeredBuildDeps("dvtmSource") == @["ncurses >=6.0"]
    check registeredRuntimeDeps("dvtmSource") == @["ncurses >=6.0"]
