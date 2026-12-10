## The `freeze` from-source recipe, and the interface it realizes.
##
## Facts that cannot be derived from one another, each read back: the
## release source archive and its digest, that the archive has no directory
## to strip, the version stamp the archive realization also carries, and the
## interface's Nix arm, which must name `charm-freeze` because nixpkgs'
## `freeze` is an unrelated program. The last suite runs a present build
## output: `freeze --version`, and a render of a Go fixture to SVG.

import std/[os, sequtils, strutils, tempfiles, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/freeze/repro as freezeInterface

const
  ReleaseBase = "https://github.com/charmbracelet/freeze/releases/download/v0.2.2/"
  FixtureGo = """package main

import "fmt"

// reprobuildFixture is rendered by the freeze recipe's build-output test.
func reprobuildFixture() string {
	return "rendered by freeze"
}

func main() {
	fmt.Println(reprobuildFixture())
}
"""

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

proc recipeCode(): string =
  ## `repro.nim` without its comment lines, so a check reads code only.
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

suite "freeze source recipe":
  test "pins upstream's release source archive":
    let spec = registeredFetchSpec("freezeSource")
    check spec.url == ReleaseBase & "freeze-0.2.2.tar.gz"
    check spec.hashHex ==
      "804b521da4647e008c033aeabc5f6a8ab2e04c1849ba322620ae54c177ae2494"
    check spec.hashHex == FreezeSourceSha256
    # goreleaser's source archive has no `<repo>-<version>` directory: a
    # strip of one would drop `go.mod` and every other top-level file.
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("freezeSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "freezeSource"
    check artifacts[0].artifactName == "freeze"
    check artifacts[0].kind == dakExecutable

  test "declares go at the go.mod floor and no C compiler":
    # cgo is off, so a C compiler here would be a dependency the recipe
    # does not declare. `toolchain go1.24.1` is the floor: an older `go`
    # would try to download that toolchain.
    # The fetch step adds its own tools (curl, tar, ...) to this list;
    # the recipe's own declaration is the one Go constraint.
    let deps = registeredNativeBuildDeps("freezeSource")
    check deps.filterIt(it == "go" or it.startsWith("go ")) == @["go >=1.24.1"]
    for dep in deps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("zig")

  test "stamps what upstream's release build stamps":
    # `freeze --version` then prints `freeze version v0.2.2 (80921ba)`,
    # the same line as the archive realization's binary.
    check FreezeLdflags == "-s -w -X main.Version=v0.2.2" &
      " -X main.CommitSHA=80921ba68140be487382d91b40545ce9044a31b8"
    check FreezeCommit.len == 40

  test "the recipe code builds the module root with cgo off":
    let code = recipeCode()
    check "mainPackage = \".\"" in code
    check "ldflags = FreezeLdflags" in code
    check "cgo = false" in code
    check "staticCgo" notin code

suite "freeze interface":
  test "the Nix arm is charm-freeze, not nixpkgs' unrelated freeze":
    let pkg = interfaceNamed("freeze")
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#charm-freeze"
    check pkg.nixProvisioning[0].executablePath == "bin/freeze"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "every archive arm is the recipe's release and agrees with itself":
    let pkg = interfaceNamed("freeze")
    check pkg.tarballProvisioning.len == 5
    for slice in pkg.tarballProvisioning:
      checkpoint(slice.os & "-" & slice.cpu & ": " & slice.url)
      check slice.url.startsWith(ReleaseBase & "freeze_" & FreezeVersion & "_")
      check slice.packageId == "freeze@" & FreezeVersion
      check slice.detail.version == FreezeVersion
      check slice.sha256.len == 64
      check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
      check slice.lockIdentity == "tarball:freeze@" & FreezeVersion & ":" &
        slice.os & "-" & slice.cpu & ":sha256:" & slice.sha256
      # Every archive wraps its files in `freeze_<version>_<OS>_<arch>/`.
      check slice.stripComponents == 1
      if slice.os == "windows":
        check slice.archiveType == "zip"
        check slice.executablePath == "freeze.exe"
      else:
        check slice.archiveType == "tar.gz"
        check slice.executablePath == "freeze"

  test "no platform is claimed twice":
    var seen: seq[string]
    for slice in interfaceNamed("freeze").tarballProvisioning:
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
    check seen.len == 5

suite "freeze build output":
  test "a present build output reports the release and renders SVG":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "freeze"
    if not fileExists(built):
      skip("no build output in this checkout; run " &
        "`repro build packages/source/freeze` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " --version")
      check version.exitCode == 0
      check version.output.strip() == "freeze version v0.2.2 (80921ba)"
      let dir = createTempDir("freeze-fixture-", "")
      try:
        writeFile(dir / "fixture.go", FixtureGo)
        # stdin from /dev/null: freeze renders stdin instead of the file
        # argument when stdin is a pipe, which it is under this runner.
        let render = uncontrolledExecCmdEx(quoteShell(built) & " -o " &
          quoteShell(dir / "fixture.svg") & " " &
          quoteShell(dir / "fixture.go") & " </dev/null", workingDir = dir)
        checkpoint(render.output)
        check render.exitCode == 0
        check fileExists(dir / "fixture.svg")
        if fileExists(dir / "fixture.svg"):
          let svg = readFile(dir / "fixture.svg")
          check "<svg" in svg
          check "reprobuildFixture" in svg
      finally:
        removeDir(dir)
