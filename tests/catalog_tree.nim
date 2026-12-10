## The catalog as the tree holds it, for tests that check every package.
##
## A test that names the packages it covers only covers the ones someone
## remembered to add. These helpers read `packages/<tier>/` at compile time
## instead: `catalogDirs` lists every directory there that holds a
## `repro.nim`, and `importCatalog` imports each of those modules, so a new
## package is checked by the first build after it lands, with nothing to
## register.
##
## The listing is read by the compiler, so the build that compiles a test
## depends on the directory itself: adding or removing a package changes
## what the next compile reads.

import std/[algorithm, macros, os, strutils]

import repro_project_dsl

const PackagesRoot* = currentSourcePath.parentDir.parentDir / "packages"
  ## The catalog's `packages/` directory, wherever this checkout is.

proc catalogDirs*(tier: string): seq[string] {.compileTime.} =
  ## The directory names under `packages/<tier>/` that hold a `repro.nim`,
  ## sorted. A directory without one (`packages/source/scripts/`) is not a
  ## package.
  for kind, name in walkDir(PackagesRoot / tier, relative = true):
    if kind in {pcDir, pcLinkToDir} and
        fileExists(PackagesRoot / tier / name / "repro.nim"):
      result.add(name)
  result.sort()

proc declaredPackage*(tier, dir: string): string {.compileTime.} =
  ## The name `packages/<tier>/<dir>/repro.nim` declares with its
  ## `package <name>:` line, backquotes dropped; empty when it declares none
  ## and an error when it declares more than one, which no recipe here does.
  for line in readFile(PackagesRoot / tier / dir / "repro.nim").splitLines():
    if line.startsWith("package ") and line.endsWith(":"):
      if result.len > 0:
        error("packages/" & tier & "/" & dir &
          "/repro.nim declares more than one package")
      result = line["package ".len ..< line.len - 1].strip(chars = {'`', ' '})

proc catalogImports(tier: string, only: seq[string]): NimNode {.compileTime.} =
  result = newStmtList()
  var index = 0
  for dir in catalogDirs(tier):
    if only.len > 0 and dir notin only:
      continue
    let path = PackagesRoot / tier / dir / "repro"
    result.add(nnkImportStmt.newTree(
      nnkInfix.newTree(ident("as"), newLit(path),
        ident("catalog" & (if tier == "source": "Source" else: "Interface") &
          $index))))
    inc index

macro importCatalog*(tier: static[string]): untyped =
  ## Imports `packages/<tier>/<dir>/repro.nim` for every directory
  ## `catalogDirs(tier)` lists. Every module is called `repro`, so each is
  ## imported under an alias of its own.
  catalogImports(tier, @[])

macro importCatalog*(tier: static[string], only: static[seq[string]]): untyped =
  ## As above, for the listed directories only; a name that is not a
  ## package directory imports nothing.
  catalogImports(tier, only)

proc treeInterface*(dir: string): PackageDef =
  ## The package `packages/interfaces/<dir>/repro.nim` registers under its
  ## directory's name. Matched by the file that registered it, not by name
  ## alone: a recipe that imports a stdlib module registers the stdlib's
  ## package of the same name beside it.
  let suffix = "/packages/interfaces/" & dir & "/repro.nim"
  var hits: seq[PackageDef] = @[]
  for pkg in registeredPackages():
    if pkg.packageName == dir and
        pkg.sourceFile.replace('\\', '/').endsWith(suffix):
      hits.add(pkg)
  doAssert hits.len == 1, "packages/interfaces/" & dir &
    "/repro.nim registers " & $hits.len & " packages named " & dir
  hits[0]
