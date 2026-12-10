## The `gum` from-source recipe, and the interface it realizes.
##
## Facts that cannot be derived from one another, each read back: the
## release source archive and its digest, that the archive has no directory
## to strip, and the version stamp the archive realization also carries.
## The last suite runs a present build output: `gum --version`, and
## `gum format` on a Markdown fixture.

import std/[os, sequtils, strutils, tempfiles, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/gum/repro as gumInterface

const
  ReleaseBase = "https://github.com/charmbracelet/gum/releases/download/v2.0.2/"
  FixtureMarkdown = """# Reprobuild fixture

Rendered by `gum format` in the gum recipe's build-output test.

- first item
- second item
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

suite "gum source recipe":
  test "pins upstream's release source archive":
    let spec = registeredFetchSpec("gumSource")
    check spec.url == ReleaseBase & "gum-2.0.2.tar.gz"
    check spec.hashHex ==
      "98e1699e827243a4372ae8bd53d23b01ab61fd8cfa805d92e5bf1902c944746e"
    check spec.hashHex == GumSourceSha256
    # goreleaser's source archive has no `<repo>-<version>` directory: a
    # strip of one would drop `go.mod` and every other top-level file.
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("gumSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gumSource"
    check artifacts[0].artifactName == "gum"
    check artifacts[0].kind == dakExecutable

  test "declares go at the go.mod floor and no C compiler":
    # cgo is off, so a C compiler here would be a dependency the recipe
    # does not declare.
    # The fetch step adds its own tools (curl, tar, ...) to this list;
    # the recipe's own declaration is the one Go constraint.
    let deps = registeredNativeBuildDeps("gumSource")
    check deps.filterIt(it == "go" or it.startsWith("go ")) == @["go >=1.26.7"]
    for dep in deps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("zig")

  test "stamps what upstream's release build stamps":
    # `gum --version` then prints `gum version v2.0.2 (879f048)`, the same
    # line as the archive realization's binary.
    check GumLdflags == "-s -w -X main.Version=v2.0.2" &
      " -X main.CommitSHA=879f048103adf0214b85943b52d8d65b08d772c5"

  test "the recipe code builds the module root with cgo off":
    let code = recipeCode()
    check "mainPackage = \".\"" in code
    check "ldflags = GumLdflags" in code
    check "cgo = false" in code
    check "staticCgo" notin code

suite "gum interface":
  test "the Nix arm is nixpkgs' gum":
    let pkg = interfaceNamed("gum")
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#gum"
    check pkg.nixProvisioning[0].executablePath == "bin/gum"
    check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "every archive arm is the recipe's release and agrees with itself":
    let pkg = interfaceNamed("gum")
    check pkg.tarballProvisioning.len == 5
    for slice in pkg.tarballProvisioning:
      checkpoint(slice.os & "-" & slice.cpu & ": " & slice.url)
      check slice.url.startsWith(ReleaseBase & "gum_" & GumVersion & "_")
      check slice.packageId == "gum@" & GumVersion
      check slice.detail.version == GumVersion
      check slice.sha256.len == 64
      check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
      check slice.lockIdentity == "tarball:gum@" & GumVersion & ":" &
        slice.os & "-" & slice.cpu & ":sha256:" & slice.sha256
      # Every archive wraps its files in `gum_<version>_<OS>_<arch>/`.
      check slice.stripComponents == 1
      if slice.os == "windows":
        check slice.archiveType == "zip"
        check slice.executablePath == "gum.exe"
      else:
        check slice.archiveType == "tar.gz"
        check slice.executablePath == "gum"

  test "no platform is claimed twice":
    var seen: seq[string]
    for slice in interfaceNamed("gum").tarballProvisioning:
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
    check seen.len == 5

suite "gum build output":
  test "a present build output reports the release and formats Markdown":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "gum"
    if not fileExists(built):
      skip("no build output in this checkout; run " &
        "`repro build packages/source/gum` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " --version")
      checkpoint(version.output)
      check version.exitCode == 0
      check version.output.strip() == "gum version v2.0.2 (879f048)"
      let dir = createTempDir("gum-fixture-", "")
      try:
        writeFile(dir / "fixture.md", FixtureMarkdown)
        let formatted = uncontrolledExecCmdEx(quoteShell(built) &
          " format <" & quoteShell(dir / "fixture.md"), workingDir = dir)
        checkpoint(formatted.output)
        check formatted.exitCode == 0
        check "Reprobuild fixture" in formatted.output
        check "first item" in formatted.output
        check "second item" in formatted.output
      finally:
        removeDir(dir)
