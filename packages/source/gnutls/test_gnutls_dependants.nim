## Every catalog recipe that depends on GnuTLS resolves a release at or
## above the security floor.
##
## The check reads every ``packages/source/*/repro.nim`` beside this recipe
## and collects the dependency strings that name GnuTLS (``"gnutls"`` or
## ``"gnutls <range>"``, in a dependency block or in a constant the recipe
## builds one from), so a dependant added later is covered without editing
## this file. Each constraint is parsed with the solver's own ``uses:``
## grammar (``repro_solver/uses_constraints``) and matched against the
## versions the gnutls recipe offers.
##
## The floor is written here, not taken from the recipe: putting an older
## release (3.8.8) back into ``versions:``, or a dependant pinning one,
## fails this test.

import std/[algorithm, os, strutils, unittest]

import repro_project_dsl
import repro_solver/[uses_constraints, version_constraints]

import ./repro

const GnutlsSecurityFloor = "3.8.14"
  ## The first release with every fix this catalog requires: the
  ## hostname-check fixes CVE-2026-42012 and CVE-2026-42013 and the
  ## certificate-verification bypass fixes of 3.8.13, and the
  ## name-constraint hardening of 3.8.14.

type GnutlsDependency = object
  recipe: string     ## the dependant's selector (its directory name)
  line: int          ## the line of ``repro.nim`` the string is on
  constraint: string ## the dependency string, e.g. ``gnutls >=3.7``

proc gnutlsDependencies(): seq[GnutlsDependency] =
  ## Every GnuTLS dependency string in the other source recipes.
  let sourceRoot = currentSourcePath.parentDir.parentDir
  var recipes: seq[(string, string)]
  for kind, dir in walkDir(sourceRoot):
    if kind == pcDir and dir.extractFilename != "gnutls" and
        fileExists(dir / "repro.nim"):
      recipes.add((dir.extractFilename, dir / "repro.nim"))
  recipes.sort()
  for (selector, path) in recipes:
    var lineNo = 0
    for line in lines(path):
      inc lineNo
      if line.strip().startsWith("#"):
        continue
      var start = 0
      while true:
        let open = line.find("\"gnutls", start)
        if open < 0:
          break
        let close = line.find('"', open + 1)
        if close < 0:
          break
        let text = line[open + 1 ..< close]
        if text == "gnutls" or text.startsWith("gnutls "):
          result.add(GnutlsDependency(recipe: selector, line: lineNo,
            constraint: text))
        start = close + 1

proc offeredVersions(): seq[string] =
  for entry in registeredVersions("gnutlsSource"):
    result.add(entry.version)

proc atOrAboveFloor(version: string): bool =
  cmpSemver(parseSemver(version), parseSemver(GnutlsSecurityFloor)) >= 0

suite "gnutls dependants resolve the security floor":
  let dependencies = gnutlsDependencies()
  let offered = offeredVersions()

  test "the recipe offers only releases at or above the floor":
    check offered.len > 0
    for version in offered:
      checkpoint("gnutls recipe offers " & version)
      check atOrAboveFloor(version)

  test "the catalog has GnuTLS dependants to check":
    for dep in dependencies:
      checkpoint(dep.recipe & "/repro.nim:" & $dep.line & ": " &
        dep.constraint)
    check dependencies.len > 0

  test "every dependant resolves a release at or above the floor":
    for dep in dependencies:
      let where = dep.recipe & "/repro.nim:" & $dep.line & " \"" &
        dep.constraint & "\""
      checkpoint(where)
      let parsed = parseReproUsesConstraint(dep.constraint,
        file = dep.recipe & "/repro.nim", line = dep.line)
      check parsed.kind != uckUnparseable
      check parsed.name == "gnutls"
      var admitted: seq[string]
      for version in offered:
        if satisfies(parseSemver(version), parsed.range):
          admitted.add(version)
      # The dependant resolves something the recipe offers ...
      check admitted.len > 0
      # ... and whichever admitted release a solve selects, it is patched.
      for version in admitted:
        checkpoint(where & " admits " & version)
        check atOrAboveFloor(version)
