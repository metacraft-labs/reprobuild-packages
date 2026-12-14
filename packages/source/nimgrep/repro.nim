## ``nimgrep`` -- Nim's grep and search-and-replace tool (PEG and Perl
## regular expressions, Nim-style identifier matching), built from the
## catalog's Nim fork (metacraft-labs/nim 2.3.1, the tree the ``nim-fork``
## recipe builds).
##
## nimgrep is one module of the Nim tree, ``tools/nimgrep.nim``, and uses
## the standard library only. ``../nim_tool_sources.nim`` names the tree and
## how every Nim tool here is compiled.
##
## Build: ``nim c -d:release tools/nimgrep.nim``, the command ``koch tools``
## runs, against the tree's standard library.
##
## Run time: nimgrep's Perl-style patterns come from ``std/re``, which loads
## PCRE1 (``libpcre.so.3``, ``.so.1`` or ``.so``) when the program starts,
## so PCRE1 is the one runtime dependency; Spack's ``nim`` package depends on
## the same library for the same reason. It is named by the identity the
## standard library gives PCRE1, ``pcre-config`` (package id ``pcre``,
## realized from nixpkgs's ``pcre.dev``, whose closure carries the library):
## the catalog's ``pcre`` recipe (8.45, the last PCRE1 release) builds the
## library but has no interface of its own, so a ``pcre`` dependency would
## not resolve from a host or an archive. Upstream's own Linux binaries link
## PCRE statically instead, Spack's ``nim`` adds PCRE's directory to the run
## path of the programs that use it, and Nixpkgs, which no longer carries
## PCRE1, does not build nimgrep. This recipe keeps the standard library's
## default: the shared library, loaded by name from the loader's search
## path. The install tree is the one binary, ``usr/bin/nimgrep``. It reports
## its own version (``2.0.0``), not Nim's.
##
## Digests: the ``nim-fork`` recipe's (see ``../nim_tool_sources.nim``).

import std/os

import repro_project_dsl

import ../nim_tool_sources

const
  NimgrepVersion* = NimToolsNimVersion
  NimgrepNativeBuildDeps* = NimToolNativeBuildDeps
  NimgrepRuntimeDeps* = ["pcre-config"]
    ## PCRE1, by the standard library's identity for it (see the header).

proc nimgrepBuildScript*(buildDir, sourcesDir: string): string =
  ## The build edge's program: assemble the fork's tree, compile nimgrep and
  ## stage it as `<buildDir>/destdir/usr/bin/nimgrep`. Exposed for the
  ## tests.
  let srcRoot = buildDir / "src"
  let tree = srcRoot / "nim"
  let dest = buildDir / "destdir" / "usr" / "bin"
  result = "set -e; rm -rf " & shellQuote(buildDir) & "; "
  result.add(nimTreeSetup(sourcesDir, tree))
  result.add(nimToolCompile(tree, srcRoot, tree, buildDir / "nimcache",
    "bin/nimgrep", "tools/nimgrep.nim", ["-d:release"]))
  result.add("mkdir -p " & shellQuote(dest) & "; ")
  result.add("cp " & shellQuote(tree / "bin" / "nimgrep") & " " &
    shellQuote(dest / "nimgrep"))

package nimgrepSource:
  versions:
    "2.3.1":
      sourceRevision = NimToolsNimRevision
      sourceUrl = NimToolsNimSource.url
      sourceRepository = NimToolsNimRepository

  nativeBuildDeps:
    ## The build host's Nim compiles nimgrep (``../nim_tool_sources``).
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

  executable nimgrep:
    discard

  build:
    setCurrentOwningPackageOverride("nimgrepSource")
    try:
      emitNimToolBuild("nimgrepSource", "nimgrep", nimToolsNimArchives(),
        nimgrepBuildScript, "bin/nimgrep", ["sh", "nim", "gcc", "cp",
          "mkdir", "rm"])
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## ``std/re`` loads PCRE1 when nimgrep starts.
    "pcre-config"
