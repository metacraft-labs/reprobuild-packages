## The `textql` from-source recipe, the interface it realizes, and the
## shared SQL-over-files fixture.
##
## What the recipe pins (commit archive, command path, static cgo with the
## SQLite amalgamation, upstream's version stamp) is read back below, then
## compared with the interface's Nix arm. The last suite runs a present
## build output: its version, and the GROUP BY over
## `tests/fixtures/sql-over-files` that the other SQL-over-files recipes run
## too.

import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro as textqlRecipe
import ../../interfaces/textql/repro as textqlInterface

const
  FixtureDir = currentSourcePath.parentDir / ".." / ".." / ".." / "tests" /
    "fixtures" / "sql-over-files"

proc recipeCode(): string =
  ## The recipe's code with comments dropped, so a word in prose cannot
  ## satisfy or fail a check on the code.
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"): result.add(line & "\n")

suite "textql source recipe":
  test "pins the upstream commit archive":
    let spec = registeredFetchSpec("textqlSource")
    check spec.url == "https://github.com/dinedal/textql/archive/" &
      "fca00ecc76c8d9891b195ad2c1359d39f0213604.tar.gz"
    check spec.hashHex ==
      "cc4b9af515ee1357757d0e4cbd1da2813e4487b39f4994f0374f6b4533df32ec"
    # A GitHub commit archive wraps its tree in one `<repo>-<commit>`
    # directory; without the strip `go.mod` would land a level too deep.
    check spec.extractStrip == 1
    check TextqlCommit.len == 40
    check TextqlCommit in spec.url

  test "publishes the single command":
    let artifacts = registeredArtifacts("textqlSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "textqlSource"
    check artifacts[0].artifactName == "textql"
    check artifacts[0].kind == dakExecutable

  test "go is new enough for go.mod and zig is the C toolchain":
    var go, zig = false
    # What the recipe declares, without the tools the fetch step adds.
    let deps = registeredAuthoredNativeBuildDeps("textqlSource")
    for dep in deps:
      if dep.startsWith("go"):
        go = true
        # go.mod says `go 1.13`, a minimum toolchain.
        check dep.contains("1.13")
      if dep.startsWith("zig"): zig = true
      # zig is the C compiler of the static build; a host compiler
      # appearing here would be a second, undeclared C toolchain.
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("cargo")
    check go and zig
    check deps.len == 2

  test "the build is upstream's: cgo SQLite, VERSION-stamped":
    let code = recipeCode()
    check "staticCgo = true" in code
    check "cgo = false" notin code
    check TextqlMainPackage == "./textql"
    # Upstream's Makefile stamps the `VERSION` file, and `textql -version`
    # prints it.
    check "-X main.VERSION=2.0.3" in TextqlLdflags
    check TextqlLdflags.startsWith("-s -w ")

suite "textql interface":
  proc iface(): PackageDef =
    for pkg in registeredPackages():
      if pkg.packageName == "textql":
        return pkg
    doAssert false, "no textql interface registered"

  test "upstream publishes no binaries, so there is no archive arm":
    check iface().tarballProvisioning.len == 0

  test "the Nix arm and the recipe realize the same tree":
    let pkg = iface()
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#textql"
    # Both realizations publish the same command.
    check pkg.nixProvisioning[0].executablePath == "bin/textql"
    check pkg.nixProvisioning[0].version == TextqlNixpkgsVersion
    check TextqlNixpkgsVersion == textqlRecipe.TextqlVersion

suite "textql build output":
  test "a present build prints its version and runs the shared GROUP BY":
    let bin = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "textql"
    if not fileExists(bin):
      skip("no build output in this checkout; run `repro build packages/source/textql` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(bin) & " -version")
      check version.exitCode == 0
      check version.output.strip() == textqlRecipe.TextqlVersion
      let kind = uncontrolledExecCmdEx("file -b " & quoteShell(bin))
      check "statically linked" in kind.output
      # textql names a file's table by its base name; `-header` reads the
      # header row, `-output-header` writes one. Standard input that is not
      # a terminal becomes a table too, so the query reads from /dev/null.
      let query = uncontrolledExecCmdEx(quoteShell(bin) &
        " -header -output-header -sql " & quoteShell(
          "SELECT city, COUNT(*) AS n, SUM(amount) AS total " &
          "FROM sales GROUP BY city ORDER BY city") &
        " sales.csv </dev/null",
        workingDir = FixtureDir)
      check query.exitCode == 0
      check query.output == readFile(FixtureDir / "group-by-city.csv")
