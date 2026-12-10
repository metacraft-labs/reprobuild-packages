## The `gh` from-source recipe.
##
## The commit, the archive digest, the version stamp and the version of the
## public `gh` interface cannot be derived from one another: a bump that moved
## one and not the others would still compile. Each is read back below --
## the stamp from the ldflags the build passes, the version from the
## standard-library interface's own archive arms, and the Go floor against
## the Go toolchains the catalog can provide.
##
## With `REPRO_PACKAGES_VERIFY_DOWNLOADS=1` the last case also fetches the
## pinned commit with `git`, checks its tree against `GhTreeId` and rebuilds
## the archive to compare with the pinned digest. Without it that case says
## so loudly and does nothing: CI does not download sources.

import std/[os, osproc, sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/packages/gh as ghInterface
import repro_dsl_stdlib/packages/go as goInterface
import ./repro

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

proc versionParts(v: string): seq[int] =
  for part in v.split('.'):
    result.add(parseInt(part))

proc atLeast(version, floor: string): bool =
  let a = versionParts(version)
  let b = versionParts(floor)
  for i in 0 ..< max(a.len, b.len):
    let x = if i < a.len: a[i] else: 0
    let y = if i < b.len: b[i] else: 0
    if x != y: return x > y
  true

proc archiveVersions(pkg: PackageDef): seq[string] =
  ## The version every release-archive arm states as `packageId`.
  for slice in pkg.tarballProvisioning:
    let parts = slice.packageId.split('@')
    if parts.len == 2 and parts[1].len > 0:
      result.add(parts[1])

suite "gh source recipe":
  test "pins the tag's commit as a git archive":
    let spec = registeredFetchSpec("ghSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/cli/cli.git"
    check spec.gitRevision == "f96972ce1c11fdb8eaa556257fde962a363dffde"
    check spec.gitRevision == GhCommit
    check spec.hashHex ==
      "09462d9e8faf6a1b16baad62ccb5f33f08fc6e65d4b06952b6ff476d3c0cee5d"
    check spec.hashHex == GhArchiveSha256
    # A git archive has no top-level directory to strip.
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("ghSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "ghSource"
    check artifacts[0].artifactName == "gh"
    check artifacts[0].kind == dakExecutable

  test "realizes the version the gh interface's archives pin":
    # An alternative REALIZATION of one package, not a second package: the
    # standard library's `gh` interface pins its release archives, and the
    # recipe must build that same release.
    let versions = archiveVersions(interfaceNamed("gh"))
    check versions.len > 0
    for version in versions:
      check version == GhVersion
    let declared = registeredVersions("ghSource")
    check declared.len == 1
    check declared[0].version == GhVersion

  test "stamps the version and the commit date where upstream does":
    # The `-X` targets are upstream's `internal/build` variables; a wrong
    # package path links silently and leaves `gh --version` at `DEV`.
    let flags = GhLdflags.splitWhitespace()
    check flags == @[
      "-X", "github.com/cli/cli/v2/internal/build.Version=" & GhVersion,
      "-X", "github.com/cli/cli/v2/internal/build.Date=" & GhCommitDate]
    # The tag's commit date, not a build day, so builds stay identical.
    check GhCommitDate == "2026-05-27"

  test "declares a Go floor the catalog's Go satisfies":
    let deps = registeredNativeBuildDeps("ghSource")
    var floors: seq[string] = @[]
    for dep in deps:
      if dep.startsWith("go "):
        floors.add(dep)
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    # One Go floor, not two competing ones: go.mod's `go 1.26.0`.
    check floors == @["go >=1.26"]
    # Some Linux x86_64 Go the catalog provides must meet it, or the engine
    # cannot provision the build at all.
    let floor = floors[0].split(">=")[1].strip()
    var linuxGo: seq[string] = @[]
    for slice in interfaceNamed("go").tarballProvisioning:
      let parts = slice.packageId.split('@')
      if "linux-amd64" in slice.url and parts.len == 2:
        linuxGo.add(parts[1])
    check linuxGo.len > 0
    check linuxGo.anyIt(atLeast(it, floor))

  test "the pinned commit's tree and archive (network)":
    if getEnv("REPRO_PACKAGES_VERIFY_DOWNLOADS") != "1":
      echo "SKIP-LOUD: the source download leg needs " &
        "REPRO_PACKAGES_VERIFY_DOWNLOADS=1; it did NOT run"
    else:
      let dir = getTempDir() / ("gh-source-" & $getCurrentProcessId())
      let repo = dir / "repo.git"
      createDir(dir)
      defer: removeDir(dir)
      let q = quoteShell(repo)
      let fetched = execCmdEx("git init -q " & q & " && git -C " & q &
        " remote add origin " & quoteShell(GhRepository) & " && git -C " & q &
        " fetch -q --depth 1 origin " & GhCommit & " && git -C " & q &
        " checkout -q FETCH_HEAD")
      check fetched.exitCode == 0
      # Independent of the git that writes the archive.
      let tree = execCmdEx("git -C " & q & " rev-parse HEAD^{tree}")
      check tree.output.strip() == GhTreeId
      # Depends on it: a mismatch here with the tree above agreeing means
      # this git writes different archive bytes, not a different source.
      let gitVersion = execCmdEx("git --version").output.strip()
      checkpoint("archive written by " & gitVersion)
      let digest = execCmdEx("git -C " & q &
        " archive --format=tar HEAD | sha256sum")
      check digest.output.splitWhitespace()[0] == GhArchiveSha256
