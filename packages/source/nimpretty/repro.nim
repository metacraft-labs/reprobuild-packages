## ``nimpretty`` -- the Nim source formatter, built from the catalog's Nim
## fork (metacraft-labs/nim 2.3.1, the tree the ``nim-fork`` recipe builds).
##
## nimpretty is a program of the Nim tree (``nimpretty/nimpretty.nim``): it
## runs the compiler's own lexer, parser and layouter over a file and writes
## it back in the standard style, so it formats by the grammar of the
## compiler it is built from, here the catalog's fork.
## ``../nim_tool_sources.nim`` names the tree and how every Nim tool here is
## compiled.
##
## Build: ``nim c -d:release nimpretty/nimpretty.nim``, the command ``koch
## tools`` runs (``bundleNimpretty``), against the tree's standard
## library. ``nimpretty.nim.cfg`` defines ``nimpretty``.
##
## nimpretty reads no standard library and no configuration at run time, so
## the install tree is the one binary, ``usr/bin/nimpretty``. It reports its
## own version (``0.2``), not Nim's.
##
## The standard library's ``nim`` package (2.2.10) also offers a
## ``nimpretty`` command, from its release archives: a profile that holds
## both has two, and prefix order picks one.
##
## Digests: the ``nim-fork`` recipe's (see ``../nim_tool_sources.nim``).

import std/os

import repro_project_dsl

import ../nim_tool_sources

const
  NimprettyVersion* = NimToolsNimVersion
  NimprettyNativeBuildDeps* = NimToolNativeBuildDeps

proc nimprettyBuildScript*(buildDir, sourcesDir: string): string =
  ## The build edge's program: assemble the fork's tree, compile nimpretty and
  ## stage it as `<buildDir>/destdir/usr/bin/nimpretty`. Exposed for the
  ## tests.
  let srcRoot = buildDir / "src"
  let tree = srcRoot / "nim"
  let dest = buildDir / "destdir" / "usr" / "bin"
  result = "set -e; rm -rf " & shellQuote(buildDir) & "; "
  result.add(nimTreeSetup(sourcesDir, tree))
  result.add(nimToolCompile(tree, srcRoot, tree, buildDir / "nimcache",
    "bin/nimpretty", "nimpretty/nimpretty.nim", ["-d:release"]))
  result.add("mkdir -p " & shellQuote(dest) & "; ")
  result.add("cp " & shellQuote(tree / "bin" / "nimpretty") & " " &
    shellQuote(dest / "nimpretty"))

package nimprettySource:
  versions:
    "2.3.1":
      sourceRevision = NimToolsNimRevision
      sourceUrl = NimToolsNimSource.url
      sourceRepository = NimToolsNimRepository

  nativeBuildDeps:
    ## The build host's Nim compiles nimpretty (``../nim_tool_sources``).
    "nim >=2.3"
    "gcc >=11"
    "sh"
    "cp"
    "find"
    "mkdir"
    "rm"
    "ln"
    ## What the pinned fetches of the fork's archives run.
    "curl"
    "sha256sum"
    "tar"
    "gzip"
    "mv"

  config:
    discard

  executable nimpretty:
    discard

  build:
    setCurrentOwningPackageOverride("nimprettySource")
    try:
      emitNimToolBuild("nimprettySource", "nimpretty", nimToolsNimArchives(),
        nimprettyBuildScript, "bin/nimpretty", ["sh", "nim", "gcc", "cp",
          "mkdir", "rm"])
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
