## The `octosql` from-source recipe, the interface it realizes, and the
## shared SQL-over-files fixture.
##
## What the recipe pins (tag archive, command path, cgo off, upstream's
## build tag and version stamp) is read back below, then compared with the
## interface's release-archive arm. The last suite runs a present build
## output: its version, and the GROUP BY over `tests/fixtures/sql-over-files`
## that the other SQL-over-files recipes run too.

import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro as octosqlRecipe
import ../../interfaces/octosql/repro as octosqlInterface

const
  FixtureDir = currentSourcePath.parentDir / ".." / ".." / ".." / "tests" /
    "fixtures" / "sql-over-files"

proc recipeCode(): string =
  ## The recipe's code with comments dropped, so a word in prose cannot
  ## satisfy or fail a check on the code.
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"): result.add(line & "\n")

suite "octosql source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("octosqlSource")
    check spec.url ==
      "https://github.com/cube2222/octosql/archive/refs/tags/v0.13.0.tar.gz"
    check spec.hashHex ==
      "e22bdb710ca0609019b842df347990ff9aed4f3635f5308ff1acf50d093b7942"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip `go.mod` would land a level too deep.
    check spec.extractStrip == 1
    check OctosqlCommit.len == 40

  test "publishes the single command":
    let artifacts = registeredArtifacts("octosqlSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "octosqlSource"
    check artifacts[0].artifactName == "octosql"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    # cgo is off, so the Go toolchain is the whole toolchain. A C compiler
    # appearing here would be a dependency the build does not use.
    # What the recipe declares, without the tools the fetch step adds.
    let deps = registeredAuthoredNativeBuildDeps("octosqlSource")
    var sawGo = false
    for dep in deps:
      if dep.startsWith("go"):
        sawGo = true
        # go.mod says `go 1.18`, a minimum toolchain.
        check dep.contains("1.18")
      check not dep.startsWith("zig")
      check not dep.startsWith("gcc")
      check not dep.startsWith("cargo")
    check sawGo
    check deps.len == 1

  test "the build is upstream's release build: cgo off, purego, stamped":
    let code = recipeCode()
    check "cgo = false" in code
    check "staticCgo" notin code
    check OctosqlMainPackage == "."
    check OctosqlTags == @["purego"]
    check "-X github.com/cube2222/octosql/cmd.VERSION=0.13.0" in
      OctosqlLdflags
    check OctosqlLdflags.startsWith("-s -w ")

suite "octosql interface":
  proc iface(): PackageDef =
    for pkg in registeredPackages():
      if pkg.packageName == "octosql":
        return pkg
    doAssert false, "no octosql interface registered"

  test "the archive arm and the recipe realize the same release":
    let pkg = iface()
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.detail.version == octosqlRecipe.OctosqlVersion
    check slice.url.endsWith("/v0.13.0/octosql_0.13.0_linux_amd64.tar.gz")
    check slice.sha256 == OctosqlLinuxX64Sha256
    check slice.archiveType == "tar.gz"
    # Both realizations publish the same command.
    check slice.executablePath == "octosql"

  test "the Nix arm names the release the pinned nixpkgs carries":
    let pkg = iface()
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#octosql"
    check pkg.nixProvisioning[0].executablePath == "bin/octosql"
    check pkg.nixProvisioning[0].version == octosqlRecipe.OctosqlVersion

suite "octosql build output":
  test "a present build prints its version and runs the shared GROUP BY":
    let bin = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "octosql"
    if not fileExists(bin):
      skip("no build output in this checkout; run `repro build packages/source/octosql` first")
    else:
      # octosql sends usage telemetry unless told not to, and keeps its
      # state under $HOME; the run gets a scratch home and no telemetry.
      let home = getTempDir() / "octosql-test-home"
      createDir(home)
      let env = "HOME=" & quoteShell(home) & " OCTOSQL_NO_TELEMETRY=1 "
      let version = uncontrolledExecCmdEx(env & quoteShell(bin) &
        " --version")
      check version.exitCode == 0
      check version.output.strip() == "octosql version " &
        octosqlRecipe.OctosqlVersion
      let kind = uncontrolledExecCmdEx("file -b " & quoteShell(bin))
      check "statically linked" in kind.output
      # octosql reads a file named in FROM relative to the working
      # directory; aggregates without aliases would be named `count` and
      # `sum_amount`.
      let query = uncontrolledExecCmdEx(env & quoteShell(bin) &
        " --output csv " & quoteShell(
          "SELECT city, COUNT(*) AS n, SUM(amount) AS total " &
          "FROM sales.csv GROUP BY city ORDER BY city"),
        workingDir = FixtureDir)
      check query.exitCode == 0
      check query.output == readFile(FixtureDir / "group-by-city.csv")
