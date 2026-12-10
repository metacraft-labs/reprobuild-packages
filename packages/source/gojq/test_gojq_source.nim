## The `gojq` from-source recipe, and its agreement with the release archives
## `packages/interfaces/gojq` realizes the same package from.
##
## Read back below: the source pin, the toolchain floor `go.mod` sets, and
## the revision stamp, which has to name the commit the pinned tag does so
## that both realizations report the same `gojq --version`.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/gojq/repro as gojqInterface

proc gojqInterfacePackage(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "gojq")
  doAssert hits.len == 1, "expected one interface named gojq, found " &
    $hits.len
  hits[0]

suite "gojq source recipe":
  test "pins the tag archive":
    let spec = registeredFetchSpec("gojqSource")
    check spec.url ==
      "https://github.com/itchyny/gojq/archive/refs/tags/v0.12.20.tar.gz"
    check spec.url == GojqSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "7a52db203c779c88eea3ad70d6e7f10daac804e0def4198a5766a41bf6f00141"
    check spec.hashHex == GojqSourceSha256
    # A GitHub tag archive wraps its tree in one `gojq-0.12.20/` directory.
    check spec.extractStrip == 1

  test "records the version it fetches":
    let versions = registeredVersions("gojqSource")
    check versions.len == 1
    check versions[0].version == GojqVersion
    check GojqVersion == "0.12.20"
    check ("/v" & GojqVersion & ".tar.gz") in registeredFetchSpec("gojqSource").url

  test "publishes the single command gojq":
    let artifacts = registeredArtifacts("gojqSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gojqSource"
    check artifacts[0].artifactName == "gojq"
    check artifacts[0].kind == dakExecutable

  test "asks for the Go go.mod requires, and no C toolchain":
    var sawGo = false
    for dep in registeredNativeBuildDeps("gojqSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod says `go 1.24.0`, a minimum toolchain.
        check dep == "go >=1.24.0"
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("zig")
      # The from-source-go convention declines a recipe that also names a
      # competing driver.
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    check sawGo

  test "stamps the revision of the pinned tag, as upstream's release does":
    check GojqMainPackage == "./cmd/gojq"
    check GojqCommit.len == 40
    check GojqCommit.allIt(it in HexDigits)
    # Upstream's Makefile stamps `git rev-parse --short HEAD`: seven digits.
    check GojqRevision.len == 7
    check GojqCommit.startsWith(GojqRevision)
    check GojqLdflags ==
      "-s -w -X github.com/itchyny/gojq/cli.revision=" & GojqRevision
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"):
        code.add(line & "\n")
    # Pure Go: neither cgo nor static cgo through zig, and no debug tag.
    check "cgo = true" notin code
    check "staticCgo = true" notin code
    check "gojq_debug\"" notin code
    check "binaryName = \"gojq\"" in code

suite "gojq interface and source recipe agree":
  test "the archives publish the same command":
    let pkg = gojqInterfacePackage()
    check pkg.tarballProvisioning.len == 6
    for slice in pkg.tarballProvisioning:
      check slice.executablePath.changeFileExt("") == "gojq"
      # Every archive wraps the executable in one versioned directory.
      check slice.stripComponents == 1
    for slice in pkg.nixProvisioning:
      check slice.executablePath == "bin/gojq"

  test "the archives realize the version the recipe builds":
    let pkg = gojqInterfacePackage()
    for slice in pkg.tarballProvisioning:
      check slice.packageId == "gojq@" & GojqVersion
      # Every arm declares the version it realizes; a ranged `uses:` can
      # select only an arm that does.
      check slice.detail.version == GojqVersion
      check slice.url.startsWith(
        "https://github.com/itchyny/gojq/releases/download/v" & GojqVersion &
        "/gojq_v" & GojqVersion & "_")
      check slice.lockIdentity.startsWith("tarball:gojq@" & GojqVersion &
        ":" & slice.os & "-" & slice.cpu & ":sha256:")

  test "every archive is pinned by a SHA-256":
    let pkg = gojqInterfacePackage()
    var platforms: seq[string] = @[]
    for slice in pkg.tarballProvisioning:
      let digest = slice.lockIdentity.split(":sha256:")[^1]
      check digest.len == 64
      check digest.allIt(it in HexDigits)
      check digest == slice.sha256
      platforms.add(slice.os & "-" & slice.cpu)
    check platforms.deduplicate().len == platforms.len
    for platform in ["linux-x86_64", "linux-aarch64", "macos-x86_64",
                     "macos-aarch64", "windows-x86_64", "windows-aarch64"]:
      check platform in platforms

  test "each slice's URL names the platform its os and cpu claim":
    # Upstream spells platforms its own way (`amd64`, `darwin`), not the
    # DSL's `cpu`/`os`, so the mapping is typed by hand in every slice; a
    # slice whose URL names one platform and whose `cpu`/`os` claim another
    # would pass every shape check above.
    const Base =
      "https://github.com/itchyny/gojq/releases/download/v0.12.20/gojq_v0.12.20_"
    const Published = [
      ("linux", "x86_64", "linux_amd64.tar.gz", "tar.gz"),
      ("linux", "aarch64", "linux_arm64.tar.gz", "tar.gz"),
      ("macos", "x86_64", "darwin_amd64.zip", "zip"),
      ("macos", "aarch64", "darwin_arm64.zip", "zip"),
      ("windows", "x86_64", "windows_amd64.zip", "zip"),
      ("windows", "aarch64", "windows_arm64.zip", "zip"),
    ]
    let slices = gojqInterfacePackage().tarballProvisioning
    check slices.len == Published.len
    for (os, cpu, asset, archiveType) in Published:
      checkpoint(os & "-" & cpu)
      let hits = slices.filterIt(it.os == os and it.cpu == cpu)
      check hits.len == 1
      if hits.len == 1:
        check hits[0].url == Base & asset
        check hits[0].archiveType == archiveType
