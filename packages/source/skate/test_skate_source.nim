## The `skate` from-source recipe, and the interface it realizes.
##
## Facts that cannot be derived from one another, each read back: the
## release source archive and its digest, that the archive has no directory
## to strip, and that no `-X` stamp is passed (1.1.0 has no variable to
## receive one). The last suite runs a present build output: `--version`,
## and a `set` and `get` round trip in a scratch store.

import std/[os, sequtils, strutils, tempfiles, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/skate/repro as skateInterface

const
  ReleaseBase = "https://github.com/charmbracelet/skate/releases/download/v1.1.0/"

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

suite "skate source recipe":
  test "pins upstream's release source archive":
    let spec = registeredFetchSpec("skateSource")
    check spec.url == ReleaseBase & "skate-1.1.0.tar.gz"
    check spec.hashHex ==
      "faff45b7fc08ea8ab5402e685a06f822f01400b1ec6cc0cf7e2dbee1ddb789f8"
    check spec.hashHex == SkateSourceSha256
    # goreleaser's source archive has no `<repo>-<version>` directory: a
    # strip of one would drop `go.mod` and every other top-level file.
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("skateSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "skateSource"
    check artifacts[0].artifactName == "skate"
    check artifacts[0].kind == dakExecutable

  test "declares go at the go.mod floor and no C compiler":
    # cgo is off (Badger is pure Go), so a C compiler here would be a
    # dependency the recipe does not declare.
    # The fetch step adds its own tools (curl, tar, ...) to this list;
    # the recipe's own declaration is the one Go constraint.
    let deps = registeredNativeBuildDeps("skateSource")
    check deps.filterIt(it == "go" or it.startsWith("go ")) == @["go >=1.26.7"]
    for dep in deps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("zig")

  test "passes no -X stamp: 1.1.0 has no variable to receive one":
    # A stamp would compile and do nothing, and the recipe would look as if
    # `skate --version` reported the release.
    check SkateLdflags == "-s -w"

  test "the recipe code builds the module root with cgo off":
    let code = recipeCode()
    check "mainPackage = \".\"" in code
    check "ldflags = SkateLdflags" in code
    check "cgo = false" in code
    check "staticCgo" notin code

suite "skate interface":
  test "the Nix arm is nixpkgs' skate":
    let pkg = interfaceNamed("skate")
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#skate"
    check pkg.nixProvisioning[0].executablePath == "bin/skate"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "every archive arm is the recipe's release and agrees with itself":
    let pkg = interfaceNamed("skate")
    check pkg.tarballProvisioning.len == 5
    for slice in pkg.tarballProvisioning:
      checkpoint(slice.os & "-" & slice.cpu & ": " & slice.url)
      check slice.url.startsWith(ReleaseBase & "skate_" & SkateVersion & "_")
      check slice.packageId == "skate@" & SkateVersion
      check slice.detail.version == SkateVersion
      check slice.sha256.len == 64
      check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
      check slice.lockIdentity == "tarball:skate@" & SkateVersion & ":" &
        slice.os & "-" & slice.cpu & ":sha256:" & slice.sha256
      # Every archive wraps its files in `skate_<version>_<OS>_<arch>/`.
      check slice.stripComponents == 1
      if slice.os == "windows":
        check slice.archiveType == "zip"
        check slice.executablePath == "skate.exe"
      else:
        check slice.archiveType == "tar.gz"
        check slice.executablePath == "skate"

  test "no platform is claimed twice":
    var seen: seq[string]
    for slice in interfaceNamed("skate").tarballProvisioning:
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
    check seen.len == 5

suite "skate build output":
  test "a present build output runs and round-trips a key":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "skate"
    if not fileExists(built):
      skip("no build output in this checkout; run " &
        "`repro build packages/source/skate` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " --version")
      checkpoint(version.output)
      check version.exitCode == 0
      check version.output.strip() ==
        "skate version unknown (built from source)"
      let dir = createTempDir("skate-store-", "")
      try:
        let env = "SKATE_STORE=" & quoteShell(dir / "store") & " "
        let stored = uncontrolledExecCmdEx(env & quoteShell(built) &
          " set reprobuild fixture </dev/null", workingDir = dir)
        checkpoint(stored.output)
        check stored.exitCode == 0
        let got = uncontrolledExecCmdEx(env & quoteShell(built) &
          " get reprobuild </dev/null", workingDir = dir)
        checkpoint(got.output)
        check got.exitCode == 0
        check got.output.strip() == "fixture"
      finally:
        removeDir(dir)
