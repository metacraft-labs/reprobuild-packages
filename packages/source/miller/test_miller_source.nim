## The `miller` from-source recipe, and its agreement with the release
## archives `packages/interfaces/miller` realizes the same package from.
##
## The package is `miller` and the command is `mlr`; the two names cannot be
## derived from each other, so each side's spelling is read back below, as
## are the source pin, the toolchain floor `go.mod` sets and the flags.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/miller/repro as millerInterface

proc millerInterfacePackage(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "miller")
  doAssert hits.len == 1, "expected one interface named miller, found " &
    $hits.len
  hits[0]

suite "miller source recipe":
  test "pins upstream's release tarball":
    let spec = registeredFetchSpec("millerSource")
    check spec.url ==
      "https://github.com/johnkerl/miller/releases/download/v6.24.0/miller-6.24.0.tar.gz"
    check spec.url == MillerSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "708dccaf6f4772f497888e2a1646fa337231aeaf0f922e6a5d7faf78bd504b60"
    check spec.hashHex == MillerSourceSha256
    # The tarball wraps its tree in one `miller-6.24.0/` directory; without
    # the strip `go.mod` would land a level too deep.
    check spec.extractStrip == 1
    check MillerCommit.len == 40

  test "records the version it fetches":
    let versions = registeredVersions("millerSource")
    check versions.len == 1
    check versions[0].version == MillerVersion
    check MillerVersion == "6.24.0"
    check ("/v" & MillerVersion & "/") in registeredFetchSpec("millerSource").url

  test "publishes the single command mlr":
    let artifacts = registeredArtifacts("millerSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "millerSource"
    check artifacts[0].artifactName == "mlr"
    check artifacts[0].kind == dakExecutable

  test "asks for the Go go.mod requires, and no C toolchain":
    var sawGo = false
    for dep in registeredNativeBuildDeps("millerSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod says `go 1.26.10`, a minimum toolchain.
        check dep == "go >=1.26.10"
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("zig")
      # The from-source-go convention declines a recipe that also names a
      # competing driver.
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    check sawGo

  test "builds the upstream command, stripped, with nothing stamped":
    check MillerMainPackage == "./cmd/mlr"
    check MillerLdflags == "-s -w"
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"):
        code.add(line & "\n")
    # Pure Go: neither cgo nor static cgo through zig.
    check "cgo = true" notin code
    check "staticCgo = true" notin code
    check "binaryName = \"mlr\"" in code

suite "miller interface and source recipe agree":
  test "the archives publish the same command":
    let pkg = millerInterfacePackage()
    check pkg.tarballProvisioning.len == 6
    for slice in pkg.tarballProvisioning:
      check slice.executablePath.extractFilename.changeFileExt("") == "mlr"
      check slice.stripComponents == 1
    for slice in pkg.nixProvisioning:
      check slice.executablePath == "bin/mlr"

  test "the archives realize the version the recipe builds":
    let pkg = millerInterfacePackage()
    for slice in pkg.tarballProvisioning:
      check slice.packageId == "miller@" & MillerVersion
      # Every arm declares the version it realizes; a ranged `uses:` can
      # select only an arm that does.
      check slice.detail.version == MillerVersion
      check slice.url.startsWith(
        "https://github.com/johnkerl/miller/releases/download/v" &
        MillerVersion & "/miller-" & MillerVersion & "-")
      check slice.lockIdentity.startsWith("tarball:miller@" & MillerVersion &
        ":" & slice.os & "-" & slice.cpu & ":sha256:")

  test "every archive is pinned by a SHA-256":
    let pkg = millerInterfacePackage()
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
      "https://github.com/johnkerl/miller/releases/download/v6.24.0/miller-6.24.0-"
    const Published = [
      ("linux", "x86_64", "linux-amd64.tar.gz", "tar.gz"),
      ("linux", "aarch64", "linux-arm64.tar.gz", "tar.gz"),
      ("macos", "x86_64", "darwin-amd64.tar.gz", "tar.gz"),
      ("macos", "aarch64", "darwin-arm64.tar.gz", "tar.gz"),
      ("windows", "x86_64", "windows-amd64.zip", "zip"),
      ("windows", "aarch64", "windows-arm64.zip", "zip"),
    ]
    let slices = millerInterfacePackage().tarballProvisioning
    check slices.len == Published.len
    for (os, cpu, asset, archiveType) in Published:
      checkpoint(os & "-" & cpu)
      let hits = slices.filterIt(it.os == os and it.cpu == cpu)
      check hits.len == 1
      if hits.len == 1:
        check hits[0].url == Base & asset
        check hits[0].archiveType == archiveType
