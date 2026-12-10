## Contract tests for the gotop source recipe.
##
## Three facts cannot be derived from one another: the tarball is the
## GitHub tag archive of the `xxxserxxx` fork, the command lives at
## `./cmd/gotop`, and the release is stamped through `main.Version`. Each is
## read back below, the last two from the build graph itself.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildArgumentText(): string =
  ## Every argument of every build action the recipe registers, joined.
  resetBuildActionRegistry()
  buildGotopSourcePackage()
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      result.add(arg.encodedValue.replace('\x1f', ' '))
      result.add('\n')

suite "gotopSource source recipe":
  test "pins the v4.2.0 tag archive":
    let spec = registeredFetchSpec("gotopSource")
    check spec.url == GotopSourceUrl
    check spec.url ==
      "https://github.com/xxxserxxx/gotop/archive/refs/tags/v4.2.0.tar.gz"
    check spec.hashHex ==
      "e9d9041903acb6bd3ffe94e0a02e69eea53f1128274da1bfe00fe44331ccceb1"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The tag archive wraps its tree in one `gotop-4.2.0` directory.
    check spec.extractStrip == 1

    let versions = registeredVersions("gotopSource")
    check versions.len == 1
    check versions[0].version == GotopVersion
    check versions[0].sourceRevision == "v4.2.0"
    check versions[0].sourceRepository == GotopSourceRepository

  test "declares go and nothing else":
    let deps = registeredNativeBuildDeps("gotopSource")
    check deps.anyIt(it.startsWith("go "))
    for dep in deps:
      # cgo is off: a C toolchain or a competing build driver here would
      # be a dependency the build does not use.
      check not dep.startsWith("gcc")
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    check registeredAuthoredNativeBuildDeps("gotopSource") == @["go >=1.23"]
    # A static Go binary: no runtime dependency is declared, and the
    # process widget's `ps`, `kill` and `pkill` are the host's.
    check registeredRuntimeDeps("gotopSource").len == 0

  test "builds ./cmd/gotop with the release stamped in":
    let text = buildArgumentText()
    check GotopMainPackage == "./cmd/gotop"
    check GotopMainPackage in text
    check GotopLdflags == "-s -w -X main.Version=v4.2.0"
    check "-X main.Version=v4.2.0" in text
    # The build date is left at upstream's constant, so the binary does not
    # record when it was built.
    check "main.BuildDate" notin text

  test "publishes the single command":
    let artifacts = registeredArtifacts("gotopSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gotopSource"
    check artifacts[0].artifactName == "gotop"
    check artifacts[0].kind == dakExecutable

  test "realizes the same version the archive realization fetches":
    # One package with two realizations: the release binary declared in
    # `packages/interfaces/gotop` and this build must report the same
    # `gotop --version`.
    check registeredFetchSpec("gotopSource").url.contains("/v4.2.0.")
