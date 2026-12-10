## The `wishlist` from-source recipe, and the interface it realizes.
##
## Facts that cannot be derived from one another, each read back: the
## release source archive and its digest, that the archive has no directory
## to strip, the command's package path (`./cmd/wishlist`), and the version
## stamp the archive realization also carries. The last suite runs a present
## build output's `wishlist --version`.

import std/[os, sequtils, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/wishlist/repro as wishlistInterface

const
  ReleaseBase =
    "https://github.com/charmbracelet/wishlist/releases/download/v0.15.2/"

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

suite "wishlist source recipe":
  test "pins upstream's release source archive":
    let spec = registeredFetchSpec("wishlistSource")
    check spec.url == ReleaseBase & "wishlist-0.15.2.tar.gz"
    check spec.hashHex ==
      "9e72da5820f04f57a8c619e9c0439133e35c9764e7b24642f419de948dc32d0a"
    check spec.hashHex == WishlistSourceSha256
    # goreleaser's source archive has no `<repo>-<version>` directory: a
    # strip of one would drop `go.mod` and every other top-level file.
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("wishlistSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "wishlistSource"
    check artifacts[0].artifactName == "wishlist"
    check artifacts[0].kind == dakExecutable

  test "declares go at the go.mod toolchain floor and no C compiler":
    # cgo is off, so a C compiler here would be a dependency the recipe
    # does not declare. `toolchain go1.24.1` is the floor: an older `go`
    # would try to download that toolchain.
    # The fetch step adds its own tools (curl, tar, ...) to this list;
    # the recipe's own declaration is the one Go constraint.
    let deps = registeredNativeBuildDeps("wishlistSource")
    check deps.filterIt(it == "go" or it.startsWith("go ")) == @["go >=1.24.1"]
    for dep in deps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("zig")

  test "needs nothing at run time":
    # SSH sessions are opened in process; no `ssh` client is run.
    check registeredRuntimeDeps("wishlistSource").len == 0

  test "stamps what upstream's release build stamps":
    check WishlistLdflags == "-s -w -X main.Version=v0.15.2" &
      " -X main.CommitSHA=6dcef6b396223086852258bcff1aca9d368cccb5"

  test "the recipe code builds ./cmd/wishlist with cgo off":
    let code = recipeCode()
    check "mainPackage = \"./cmd/wishlist\"" in code
    check "ldflags = WishlistLdflags" in code
    check "cgo = false" in code
    check "staticCgo" notin code

suite "wishlist interface":
  test "the Nix arm is nixpkgs' wishlist":
    let pkg = interfaceNamed("wishlist")
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#wishlist"
    check pkg.nixProvisioning[0].executablePath == "bin/wishlist"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "every archive arm is the recipe's release and agrees with itself":
    let pkg = interfaceNamed("wishlist")
    check pkg.tarballProvisioning.len == 5
    for slice in pkg.tarballProvisioning:
      checkpoint(slice.os & "-" & slice.cpu & ": " & slice.url)
      check slice.url.startsWith(ReleaseBase & "wishlist_" &
        WishlistVersion & "_")
      check slice.packageId == "wishlist@" & WishlistVersion
      check slice.detail.version == WishlistVersion
      check slice.sha256.len == 64
      check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
      check slice.lockIdentity == "tarball:wishlist@" & WishlistVersion &
        ":" & slice.os & "-" & slice.cpu & ":sha256:" & slice.sha256
      # Every archive wraps its files in `wishlist_<version>_<OS>_<arch>/`.
      check slice.stripComponents == 1
      if slice.os == "windows":
        check slice.archiveType == "zip"
        check slice.executablePath == "wishlist.exe"
      else:
        check slice.archiveType == "tar.gz"
        check slice.executablePath == "wishlist"

  test "no platform is claimed twice":
    var seen: seq[string]
    for slice in interfaceNamed("wishlist").tarballProvisioning:
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
    check seen.len == 5

suite "wishlist build output":
  test "a present build output reports the release":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "wishlist"
    if not fileExists(built):
      skip("no build output in this checkout; run " &
        "`repro build packages/source/wishlist` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " --version")
      checkpoint(version.output)
      check version.exitCode == 0
      check version.output.strip() == "wishlist version v0.15.2"
