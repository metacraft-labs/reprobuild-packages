## Every catalog recipe that names ``xz`` as a dependency resolves the
## release this recipe pins.
##
## A dependency on ``xz`` names the package by its canonical identity, and
## a from-source build resolves that selector to the sibling recipe
## ``packages/source/xz``: this one. The release pinned here is therefore
## the xz those recipes build with, link against or run. For each of them
## this checks that the dependency's selector is ``xz`` itself, that its
## version range (if it has one) admits the pinned release, and that the
## pinned release is past CVE-2025-31115 (5.3.3alpha to 5.8.0; fixed in
## 5.8.1).
##
## The list below is checked against the recipes on disk: a recipe that
## declares an ``xz`` dependency and is not listed fails the suite, so a
## new dependant cannot go unchecked. Recipes whose ``fetch:`` archive is a
## ``.tar.xz`` also run ``xz``, on the fetch edge that unpacks it; the
## engine adds that tool itself, and those recipes are not listed here.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_solver/version_constraints

import ./repro as xzRecipe
import ../curl/repro as curlRecipe
import ../find/repro as findRecipe
import ../gzip/repro as gzipRecipe
import ../kernel/repro as kernelRecipe
import ../libtiff/repro as libtiffRecipe
import ../python3/repro as python3Recipe
import "../squashfs-tools/repro" as squashfsToolsRecipe
import ../tar/repro as tarRecipe

## (recipe directory, package identity) of every recipe that declares xz.
const Dependants = [
  ("curl", "curlSource"),
  ("find", "findSource"),
  ("gzip", "gzipSource"),
  ("kernel", "kernelSource"),
  ("libtiff", "libtiffSource"),
  ("python3", "python3Source"),
  ("squashfs-tools", "squashfsToolsSource"),
  ("tar", "tarSource"),
]

## The first release with the fix for CVE-2025-31115.
const FirstFixedRelease = "5.8.1"

## Names a recipe might reach for instead of ``xz``; none of them is a
## recipe in this catalog, so a dependency on one resolves to nothing here.
const OtherSpellings = ["liblzma", "lzma", "xz-utils", "xzutils", "xz-libs"]

let sourceRoot = currentSourcePath.parentDir.parentDir

proc selector(dependency: string): string =
  dependency.splitWhitespace()[0]

proc dependencies(packageName: string): seq[string] =
  ## A recipe's own dependencies: ``nativeBuildDeps:`` as authored (not
  ## the tools reprobuild's fetch and install emitters add), ``buildDeps:``
  ## and ``runtimeDeps:``.
  registeredAuthoredNativeBuildDeps(packageName) &
    registeredBuildDeps(packageName) & registeredRuntimeDeps(packageName)

proc xzUses(packageName: string): seq[string] =
  for dependency in dependencies(packageName):
    if dependency.selector == "xz":
      result.add(dependency)

proc declaresXz(recipe: string): bool =
  ## Whether a recipe's source spells an ``xz`` dependency: the string
  ## ``"xz"`` or ``"xz <range>"``.
  let text = readFile(recipe)
  var at = text.find("\"xz")
  while at >= 0:
    let next = at + 3
    if next < text.len and text[next] in {'"', ' '}:
      return true
    at = text.find("\"xz", next)

suite "the recipes that depend on xz resolve the pinned release":

  test "the dependants listed are the recipes that declare xz":
    var onDisk: seq[string] = @[]
    for kind, dir in walkDir(sourceRoot):
      let recipe = dir / "repro.nim"
      if kind == pcDir and dir.lastPathPart != "xz" and
          fileExists(recipe) and declaresXz(recipe):
        onDisk.add(dir.lastPathPart)
    onDisk.sort()
    check onDisk == Dependants.mapIt(it[0])

  test "the selector resolves to this recipe and its release":
    check currentSourcePath.parentDir == sourceRoot / "xz"
    check fileExists(sourceRoot / "xz" / "repro.nim")
    # A recipe that links xz (``buildDeps:``) compiles this recipe in with
    # its own, so the registry holds one record per such compile as well as
    # this module's. Every one of them must be the pinned release.
    let versions = registeredVersions("xzSource")
    check versions.len >= 1
    for version in versions:
      check version.version == XzVersion
      check version.sourceRevision == "v" & XzVersion
      check version.sourceUrl == XzSourceUrl

  test "each dependant names xz itself and its range admits the release":
    let pinned = registeredVersions("xzSource")[0].version
    for (dir, packageName) in Dependants:
      checkpoint dir & " (" & packageName & ")"
      let uses = xzUses(packageName)
      check uses.len > 0
      for use in uses:
        let range = use.splitWhitespace()[1 .. ^1].join(" ")
        if range.len > 0:
          checkpoint "  " & use & " against " & pinned
          check satisfies(pinned, range)
      for dependency in dependencies(packageName):
        check dependency.selector notin OtherSpellings

  test "the release the dependants resolve is past CVE-2025-31115":
    let pinned = registeredVersions("xzSource")[0].version
    checkpoint "pinned " & pinned & "; first fixed " & FirstFixedRelease
    check satisfies(pinned, ">=" & FirstFixedRelease)
