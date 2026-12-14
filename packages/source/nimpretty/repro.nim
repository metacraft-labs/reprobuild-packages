## ``nimpretty`` -- the Nim source formatter, built from upstream's Nim
## 2.4.2 source release.
##
## nimpretty is a program of the Nim tree (``nimpretty/nimpretty.nim``): it
## runs the compiler's own lexer, parser and layouter over a file and writes
## it back in the standard style, so it formats by the grammar of the
## release it is built from. ``../nim_tool_sources.nim`` names the release
## and how every Nim tool here is compiled.
##
## Build: ``nim c -d:release nimpretty/nimpretty.nim``, the command ``koch
## tools`` runs (``bundleNimpretty``), against the release's standard
## library. ``nimpretty.nim.cfg`` defines ``nimpretty``.
##
## nimpretty reads no standard library and no configuration at run time, so
## the install tree is the one binary, ``usr/bin/nimpretty``. It reports its
## own version (``0.2``), not Nim's.
##
## Digest: upstream's published checksum (see ``../nim_tool_sources.nim``).
## Built in the cloud sandbox (V2).

import std/os

import repro_project_dsl

import ../nim_tool_sources

const
  NimprettyVersion* = NimToolsNimVersion
  NimprettyNativeBuildDeps* = NimToolNativeBuildDeps

proc nimprettyBuildScript*(buildDir, sourcesDir: string): string =
  ## The build edge's program: copy the Nim release, compile nimpretty and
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
    "2.4.2":
      sourceRevision = NimToolsNimTag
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
    ## What the pinned fetch of the Nim release runs.
    "curl"
    "sha256sum"
    "tar"
    "xz"
    "mv"

  config:
    discard

  executable nimpretty:
    discard

  build:
    setCurrentOwningPackageOverride("nimprettySource")
    try:
      emitNimToolBuild("nimprettySource", "nimpretty", [NimToolsNimSource],
        nimprettyBuildScript, "bin/nimpretty", ["sh", "nim", "gcc", "cp",
          "mkdir", "rm"])
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
