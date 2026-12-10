## The `sq` from-source recipe, the interface it realizes, and the shared
## SQL-over-files fixture.
##
## What the recipe pins (tag archive, command path, static cgo with the
## SQLite amalgamation, upstream's release tags and stamps) is read back
## below, then compared with the interface's arms. The last suite runs a
## present build output: its version, and the GROUP BY over
## `tests/fixtures/sql-over-files` that the other SQL-over-files recipes run
## too.

import std/[json, os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro as sqRecipe
import ../../interfaces/sq/repro as sqInterface

const
  FixtureDir = currentSourcePath.parentDir / ".." / ".." / ".." / "tests" /
    "fixtures" / "sql-over-files"

proc recipeCode(): string =
  ## The recipe's code with comments dropped, so a word in prose cannot
  ## satisfy or fail a check on the code.
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"): result.add(line & "\n")

suite "sq source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("sqSource")
    check spec.url ==
      "https://github.com/neilotoole/sq/archive/refs/tags/v0.51.0.tar.gz"
    check spec.hashHex ==
      "fc0350854f40ef54a820744f622aac25a005c918f42e1e6181e13aff620c847a"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip `go.mod` would land a level too deep.
    check spec.extractStrip == 1
    check SqCommit.len == 40
    check SqCommit.startsWith(SqShortCommit)

  test "publishes the single command":
    let artifacts = registeredArtifacts("sqSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "sqSource"
    check artifacts[0].artifactName == "sq"
    check artifacts[0].kind == dakExecutable

  test "go is new enough for go.mod and zig is the C toolchain":
    var go, zig = false
    # What the recipe declares, without the tools the fetch step adds.
    let deps = registeredAuthoredNativeBuildDeps("sqSource")
    for dep in deps:
      if dep.startsWith("go"):
        go = true
        # go.mod says `go 1.26.1`, a minimum toolchain. 0.56 needs 1.27.4,
        # which is why the recipe stops at 0.51.0.
        check dep.contains("1.26.1")
      if dep.startsWith("zig"): zig = true
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("cargo")
    check go and zig
    check deps.len == 2

  test "the build is upstream's Linux release build, reproducibly stamped":
    let code = recipeCode()
    check "staticCgo = true" in code
    check SqMainPackage == "."
    check SqTags == @["netgo", "sqlite_vtable", "sqlite_stat4",
      "sqlite_fts5", "sqlite_introspect", "sqlite_json",
      "sqlite_math_functions"]
    # ICU is not a dependency of upstream's release build.
    check "sqlite_icu" notin SqTags
    # sq refuses to start unless its version is a `v`-prefixed semver.
    check "buildinfo.Version=v0.51.0" in SqLdflags
    check ("buildinfo.Commit=" & SqShortCommit) in SqLdflags
    # A wall-clock timestamp would make every build different bytes.
    check ("buildinfo.Timestamp=" & SqCommitDate) in SqLdflags
    check SqLdflags.startsWith("-s -w ")

suite "sq interface":
  proc iface(): PackageDef =
    for pkg in registeredPackages():
      if pkg.packageName == "sq":
        return pkg
    doAssert false, "no sq interface registered"

  test "the archive arm pins the newest release, the recipe the newest buildable one":
    let pkg = iface()
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.detail.version == SqReleaseVersion
    check slice.url.endsWith("/v0.56.1/sq-0.56.1-linux-amd64.tar.gz")
    check slice.sha256 == SqLinuxX64Sha256
    check slice.archiveType == "tar.gz"
    # The recipe deliberately builds an older release than the archive
    # (Go 1.27 and DuckDB's prebuilt libraries; see its header). Both
    # realizations publish the same command.
    check sqRecipe.SqVersion == "0.51.0"
    check SqReleaseVersion == "0.56.1"
    check slice.executablePath == "sq"

  test "the Nix arm names the release the pinned nixpkgs carries":
    let pkg = iface()
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#sq"
    check pkg.nixProvisioning[0].executablePath == "bin/sq"
    check pkg.nixProvisioning[0].version == SqNixpkgsVersion

suite "sq build output":
  test "a present build prints its version and runs the shared GROUP BY":
    let bin = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "sq"
    if not fileExists(bin):
      skip("no build output in this checkout; run `repro build packages/source/sq` first")
    else:
      # sq keeps its sources in a config directory and caches ingested
      # data under the user cache and temp directories; the run gets
      # scratch ones.
      let scratch = getTempDir() / "sq-test-home"
      createDir(scratch)
      let env = "HOME=" & quoteShell(scratch) &
        " XDG_CACHE_HOME=" & quoteShell(scratch / "cache") &
        " TMPDIR=" & quoteShell(scratch) & " "
      let sq = env & quoteShell(bin) & " --config " &
        quoteShell(scratch / "config")
      # The plain form appends "Update available: ..." to the version when
      # the network is reachable; the JSON form keeps each stamp in a field.
      let version = uncontrolledExecCmdEx(sq & " version --json")
      check version.exitCode == 0
      let stamps = parseJson(version.output)
      check stamps["version"].getStr() == "v" & sqRecipe.SqVersion
      check stamps["commit"].getStr() == sqRecipe.SqShortCommit
      check stamps["timestamp"].getStr() == sqRecipe.SqCommitDate
      let kind = uncontrolledExecCmdEx("file -b " & quoteShell(bin))
      check "statically linked" in kind.output
      # Native SQL over standard input, which sq names `data`; without
      # `--ingest.driver` it cannot tell the format of a pipe.
      let query = uncontrolledExecCmdEx(sq &
        " sql --ingest.driver=csv --csv " & quoteShell(
          "SELECT city, COUNT(*) AS n, SUM(amount) AS total " &
          "FROM data GROUP BY city ORDER BY city") & " < sales.csv",
        workingDir = FixtureDir)
      check query.exitCode == 0
      check query.output == readFile(FixtureDir / "group-by-city.csv")
