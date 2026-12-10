## The `trdsql` from-source recipe, the interface it realizes, and the
## shared SQL-over-files fixture.
##
## What the recipe pins (tag archive, command path, static cgo with the
## SQLite amalgamation, upstream's build tag and version stamp) is read back
## below, then compared with the interface's release-archive arm. The last
## suite runs a present build output: its version, and the GROUP BY over
## `tests/fixtures/sql-over-files` that the other SQL-over-files recipes run
## too.

import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro as trdsqlRecipe
import ../../interfaces/trdsql/repro as trdsqlInterface

const
  FixtureDir = currentSourcePath.parentDir / ".." / ".." / ".." / "tests" /
    "fixtures" / "sql-over-files"

proc recipeCode(): string =
  ## The recipe's code with comments dropped, so a word in prose cannot
  ## satisfy or fail a check on the code.
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"): result.add(line & "\n")

suite "trdsql source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("trdsqlSource")
    check spec.url ==
      "https://github.com/noborus/trdsql/archive/refs/tags/v1.2.3.tar.gz"
    check spec.hashHex ==
      "23a80d1c7cf44f458440ad9b6ffc5dc9305e98f191fbce102f47bf6be2c4fb17"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip `go.mod` would land a level too deep.
    check spec.extractStrip == 1
    check TrdsqlCommit.len == 40

  test "publishes the single command":
    let artifacts = registeredArtifacts("trdsqlSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "trdsqlSource"
    check artifacts[0].artifactName == "trdsql"
    check artifacts[0].kind == dakExecutable

  test "go is new enough for go.mod and zig is the C toolchain":
    var go, zig = false
    # What the recipe declares, without the tools the fetch step adds.
    let deps = registeredAuthoredNativeBuildDeps("trdsqlSource")
    for dep in deps:
      if dep.startsWith("go"):
        go = true
        # go.mod says `go 1.25.0`, a minimum toolchain.
        check dep.contains("1.25")
      if dep.startsWith("zig"): zig = true
      # zig is the C compiler of the static build; a host compiler
      # appearing here would be a second, undeclared C toolchain.
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("cargo")
    check go and zig
    check deps.len == 2

  test "the build is upstream's: cgo SQLite, math functions, v-stamped":
    let code = recipeCode()
    check "staticCgo = true" in code
    check "cgo = false" notin code
    check TrdsqlMainPackage == "./cmd/trdsql"
    check TrdsqlTags == @["sqlite_math_functions"]
    # `git describe --tags` in upstream's Makefile stamps the tag itself,
    # with its `v`, and `trdsql -version` prints it.
    check "-X github.com/noborus/trdsql.Version=v1.2.3" in TrdsqlLdflags
    check TrdsqlLdflags.startsWith("-s -w ")

suite "trdsql interface":
  proc iface(): PackageDef =
    for pkg in registeredPackages():
      if pkg.packageName == "trdsql":
        return pkg
    doAssert false, "no trdsql interface registered"

  test "the archive arm and the recipe realize the same release":
    let pkg = iface()
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.detail.version == trdsqlRecipe.TrdsqlVersion
    check slice.url.endsWith("/v1.2.3/trdsql_v1.2.3_linux_old_amd64.zip")
    check slice.sha256 == TrdsqlLinuxX64Sha256
    check slice.archiveType == "zip"
    # Both realizations publish the same command.
    check slice.executablePath == "trdsql"

  test "the Nix arm names the release the pinned nixpkgs carries":
    let pkg = iface()
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#trdsql"
    check pkg.nixProvisioning[0].executablePath == "bin/trdsql"
    check pkg.nixProvisioning[0].version == TrdsqlNixpkgsVersion

suite "trdsql build output":
  test "a present build prints its version and runs the shared GROUP BY":
    let bin = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "trdsql"
    if not fileExists(bin):
      skip("no build output in this checkout; run `repro build packages/source/trdsql` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(bin) & " -version")
      check version.exitCode == 0
      check version.output.strip() == "trdsql version v" &
        trdsqlRecipe.TrdsqlVersion
      let kind = uncontrolledExecCmdEx("file -b " & quoteShell(bin))
      check "statically linked" in kind.output
      # trdsql names a file's table by its path, here relative to the
      # fixture directory; `-ih` reads the header row, `-oh` writes one.
      let query = uncontrolledExecCmdEx(quoteShell(bin) &
        " -icsv -ih -ocsv -oh " & quoteShell(
          "SELECT city, COUNT(*) AS n, SUM(amount) AS total " &
          "FROM sales.csv GROUP BY city ORDER BY city"),
        workingDir = FixtureDir)
      check query.exitCode == 0
      check query.output == readFile(FixtureDir / "group-by-city.csv")
