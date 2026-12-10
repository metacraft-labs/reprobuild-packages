## The `dasel` from-source recipe, and its agreement with the release
## executables `packages/interfaces/dasel` realizes the same package from.
##
## Read back below: the source pin, the toolchain floor `go.mod` sets, and
## the version stamp, without which the built `dasel version` would print
## `development` instead of the release both realizations claim.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/dasel/repro as daselInterface

proc daselInterfacePackage(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "dasel")
  doAssert hits.len == 1, "expected one interface named dasel, found " &
    $hits.len
  hits[0]

suite "dasel source recipe":
  test "pins the tag archive":
    let spec = registeredFetchSpec("daselSource")
    check spec.url ==
      "https://github.com/TomWright/dasel/archive/refs/tags/v3.12.0.tar.gz"
    check spec.url == DaselSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "1564a6a5b7c8c83a25ba9b54a6f2785de9f082f8e3e56beb581dfbb1573fc63a"
    check spec.hashHex == DaselSourceSha256
    # A GitHub tag archive wraps its tree in one `dasel-3.12.0/` directory.
    check spec.extractStrip == 1
    check DaselCommit.len == 40

  test "records the version it fetches":
    let versions = registeredVersions("daselSource")
    check versions.len == 1
    check versions[0].version == DaselVersion
    check DaselVersion == "3.12.0"
    check ("/v" & DaselVersion & ".tar.gz") in
      registeredFetchSpec("daselSource").url

  test "publishes the single command dasel":
    let artifacts = registeredArtifacts("daselSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "daselSource"
    check artifacts[0].artifactName == "dasel"
    check artifacts[0].kind == dakExecutable

  test "asks for the Go go.mod requires, and no C toolchain":
    var sawGo = false
    for dep in registeredNativeBuildDeps("daselSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod says `go 1.25`, a minimum toolchain.
        check dep == "go >=1.25"
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("zig")
      # The from-source-go convention declines a recipe that also names a
      # competing driver.
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    check sawGo

  test "stamps the version upstream's release stamps":
    check DaselMainPackage == "./cmd/dasel"
    # The variable lives in the `/v3` module path; a stamp at the
    # unversioned path would be silently ignored by the linker.
    check DaselLdflags ==
      "-s -w -X github.com/tomwright/dasel/v3/internal.Version=v" &
      DaselVersion
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"):
        code.add(line & "\n")
    # Pure Go: neither cgo nor static cgo through zig.
    check "cgo = true" notin code
    check "staticCgo = true" notin code
    check "binaryName = \"dasel\"" in code

suite "dasel interface and source recipe agree":
  test "the release executables publish the same command":
    let pkg = daselInterfacePackage()
    check pkg.tarballProvisioning.len == 5
    for slice in pkg.tarballProvisioning:
      # Bare executables, renamed to the command on realize.
      check slice.archiveType == "raw"
      if slice.os == "windows":
        check slice.executablePath == "dasel.exe"
      else:
        check slice.executablePath == "dasel"
    # dasel 2 at the shared nixpkgs pin has another command line.
    check pkg.nixProvisioning.len == 0

  test "the release executables realize the version the recipe builds":
    let pkg = daselInterfacePackage()
    for slice in pkg.tarballProvisioning:
      check slice.packageId == "dasel@" & DaselVersion
      # Every arm declares the version it realizes; a ranged `uses:` can
      # select only an arm that does.
      check slice.detail.version == DaselVersion
      check slice.url.startsWith(
        "https://github.com/TomWright/dasel/releases/download/v" &
        DaselVersion & "/dasel_")
      check slice.lockIdentity.startsWith("tarball:dasel@" & DaselVersion &
        ":" & slice.os & "-" & slice.cpu & ":sha256:")

  test "every executable is pinned by a SHA-256":
    let pkg = daselInterfacePackage()
    var platforms: seq[string] = @[]
    for slice in pkg.tarballProvisioning:
      let digest = slice.lockIdentity.split(":sha256:")[^1]
      check digest.len == 64
      check digest.allIt(it in HexDigits)
      check digest == slice.sha256
      platforms.add(slice.os & "-" & slice.cpu)
    check platforms.deduplicate().len == platforms.len
    for platform in ["linux-x86_64", "linux-aarch64", "macos-x86_64",
                     "macos-aarch64", "windows-x86_64"]:
      check platform in platforms

  test "each slice's URL names the platform its os and cpu claim":
    # Upstream spells platforms its own way (`amd64`, `darwin`), not the
    # DSL's `cpu`/`os`, so the mapping is typed by hand in every slice; a
    # slice whose URL names one platform and whose `cpu`/`os` claim another
    # would pass every shape check above.
    const Base =
      "https://github.com/TomWright/dasel/releases/download/v3.12.0/dasel_"
    const Published = [
      ("linux", "x86_64", "linux_amd64", "raw"),
      ("linux", "aarch64", "linux_arm64", "raw"),
      ("macos", "x86_64", "darwin_amd64", "raw"),
      ("macos", "aarch64", "darwin_arm64", "raw"),
      ("windows", "x86_64", "windows_amd64.exe", "raw"),
    ]
    let slices = daselInterfacePackage().tarballProvisioning
    check slices.len == Published.len
    for (os, cpu, asset, archiveType) in Published:
      checkpoint(os & "-" & cpu)
      let hits = slices.filterIt(it.os == os and it.cpu == cpu)
      check hits.len == 1
      if hits.len == 1:
        check hits[0].url == Base & asset
        check hits[0].archiveType == archiveType
