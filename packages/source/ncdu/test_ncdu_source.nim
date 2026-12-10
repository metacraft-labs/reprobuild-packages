## The `ncdu` from-source recipe.
##
## What these cases guard: the pinned release archive and its published
## digest, that the build stays on the C 1.x line (no Zig), and that it
## links the catalog's wide-character ncurses without consulting the build
## machine's pkg-config.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "ncduSource dependency contract":
  test "pins the upstream 1.22 release source distribution":
    let versions = registeredVersions("ncduSource")
    check versions.len == 1
    check versions[0].version == NcduVersion
    check versions[0].sourceRevision == "v1.22"
    check versions[0].sourceUrl == NcduSourceUrl
    check versions[0].sourceRepository ==
      "https://code.blicky.net/yorhel/ncdu.git"

    let fetch = registeredFetchSpec("ncduSource")
    check fetch.kind == dfkTarball
    check fetch.url == "https://dev.yorhel.nl/download/ncdu-1.22.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex == NcduSourceSha256
    check fetch.extractStrip == 1

  test "exports the ncdu command":
    let artifacts = registeredArtifacts("ncduSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "ncdu"
    check artifacts[0].kind == dakExecutable

  test "links the catalog's ncurses and no other library":
    check registeredBuildDeps("ncduSource") == @["ncurses"]
    check registeredRuntimeDeps("ncduSource") == @["ncurses"]

  test "configure tools are build-machine dependencies only":
    let authored = registeredAuthoredNativeBuildDeps("ncduSource")
    for tool in ["awk", "cmp", "diff", "sed", "grep"]:
      check tool in authored
      check tool notin registeredBuildDeps("ncduSource")
      check tool notin registeredRuntimeDeps("ncduSource")
    let nativeDeps = registeredNativeBuildDeps("ncduSource")
    for tool in ["gcc", "make", "sh", "curl", "sha256sum", "tar", "gzip",
                 "cp", "patchelf"]:
      check nativeDeps.anyIt(it.startsWith(tool))

  test "configure finds pkg-config, though it never asks it about ncurses":
    # PKG_PROG_PKG_CONFIG fails configure outright without the program.
    check "pkg-config" in registeredAuthoredNativeBuildDeps("ncduSource")
    check "pkg-config" notin registeredBuildDeps("ncduSource")
    check "pkg-config" notin registeredRuntimeDeps("ncduSource")

  test "stays on the C implementation":
    # ncdu 2.x is written in Zig. A `zig` here would mean the recipe had
    # moved lines, and the tarball, URL and digest with it.
    check NcduVersion.startsWith("1.")
    let nativeDeps = registeredNativeBuildDeps("ncduSource")
    for absent in ["zig", "autoconf", "automake", "autoreconf"]:
      check not nativeDeps.anyIt(it.startsWith(absent))

  test "links wide-character ncurses with its split terminfo library":
    check "--with-ncursesw" in NcduConfigureOptions
    check "NCURSES_LIBS='-lncursesw -ltinfow'" in NcduConfigureOptions
    # pkg.m4 only takes the override when both halves are non-empty.
    check NcduConfigureOptions.anyIt(it.startsWith("NCURSES_CFLAGS=") and
      it.len > "NCURSES_CFLAGS=".len)
    check "--with-ncurses" notin NcduConfigureOptions
