## The `go-jsonnet` from-source recipe, and its agreement with the release
## archives `packages/interfaces/go-jsonnet` realizes the same package from.
##
## One module builds four commands; each side's list of them is read back
## below, as are the source pin, the toolchain floor `go.mod` sets and the
## flags.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import "../../interfaces/go-jsonnet/repro" as goJsonnetInterface

const Commands = ["jsonnet", "jsonnetfmt", "jsonnet-lint", "jsonnet-deps"]

proc goJsonnetInterfacePackage(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "go-jsonnet")
  doAssert hits.len == 1, "expected one interface named go-jsonnet, found " &
    $hits.len
  hits[0]

suite "go-jsonnet source recipe":
  test "pins upstream's release source archive":
    let spec = registeredFetchSpec("goJsonnetSource")
    check spec.url ==
      "https://github.com/google/go-jsonnet/releases/download/v0.22.0/go-jsonnet-v0.22.0.tar.gz"
    check spec.url == GoJsonnetSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "aa5950b15fcd6b5add8a6aafb0aaaaee495071742f3abc6825e78aa8f5faa4dc"
    check spec.hashHex == GoJsonnetSourceSha256
    # The archive wraps its tree in one `go-jsonnet-v0.22.0/` directory;
    # without the strip `go.mod` would land a level too deep.
    check spec.extractStrip == 1
    check GoJsonnetCommit.len == 40

  test "records the version it fetches":
    let versions = registeredVersions("goJsonnetSource")
    check versions.len == 1
    check versions[0].version == GoJsonnetVersion
    check GoJsonnetVersion == "0.22.0"
    check ("/v" & GoJsonnetVersion & "/") in
      registeredFetchSpec("goJsonnetSource").url

  test "publishes the four commands nixpkgs and upstream install":
    let artifacts = registeredArtifacts("goJsonnetSource")
    check artifacts.len == Commands.len
    var names: seq[string] = @[]
    for artifact in artifacts:
      check artifact.packageName == "goJsonnetSource"
      check artifact.kind == dakExecutable
      names.add(artifact.artifactName)
    for command in Commands:
      check command in names

  test "builds every command from its cmd/ package in one edge":
    check GoJsonnetMainBinary == ("jsonnet", "./cmd/jsonnet")
    var built = @[GoJsonnetMainBinary]
    built.add(GoJsonnetExtraBinaries)
    check built.len == Commands.len
    for (name, mainPackage) in built:
      check name in Commands
      check mainPackage == "./cmd/" & name
    check built.mapIt(it[0]).deduplicate().len == built.len

  test "asks for the Go go.mod requires, and no C toolchain":
    var sawGo = false
    for dep in registeredNativeBuildDeps("goJsonnetSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod says `go 1.24.5`, a minimum toolchain.
        check dep == "go >=1.24.5"
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("zig")
      # The from-source-go convention declines a recipe that also names a
      # competing driver.
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    check sawGo

  test "strips as nixpkgs and upstream do, with nothing stamped":
    check GoJsonnetLdflags == "-s -w"
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"):
        code.add(line & "\n")
    # Pure Go: the cgo-only `c-bindings` package is not built.
    check "cgo = true" notin code
    check "staticCgo = true" notin code
    check "-X " notin GoJsonnetLdflags

suite "go-jsonnet interface and source recipe agree":
  test "the archives publish the same commands":
    let pkg = goJsonnetInterfacePackage()
    check pkg.tarballProvisioning.len == 6
    for slice in pkg.tarballProvisioning:
      # The executables sit at the archive's root, beside each other.
      check slice.stripComponents == 0
      check slice.executablePath.changeFileExt("") == GoJsonnetMainBinary[0]
      if slice.os == "windows":
        check slice.executablePath == "jsonnet.exe"
      else:
        check slice.executablePath == "jsonnet"
    for slice in pkg.nixProvisioning:
      check slice.executablePath == "bin/jsonnet"

  test "the archives realize the version the recipe builds":
    let pkg = goJsonnetInterfacePackage()
    for slice in pkg.tarballProvisioning:
      check slice.packageId == "go-jsonnet@" & GoJsonnetVersion
      # Every arm declares the version it realizes; a ranged `uses:` can
      # select only an arm that does.
      check slice.detail.version == GoJsonnetVersion
      check slice.url.startsWith(
        "https://github.com/google/go-jsonnet/releases/download/v" &
        GoJsonnetVersion & "/go-jsonnet_" & GoJsonnetVersion & "_")
      check slice.lockIdentity.startsWith("tarball:go-jsonnet@" &
        GoJsonnetVersion & ":" & slice.os & "-" & slice.cpu & ":sha256:")

  test "every archive is pinned by a SHA-256":
    let pkg = goJsonnetInterfacePackage()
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
      "https://github.com/google/go-jsonnet/releases/download/v0.22.0/go-jsonnet_0.22.0_"
    const Published = [
      ("linux", "x86_64", "linux_amd64.tar.gz", "tar.gz"),
      ("linux", "aarch64", "linux_arm64.tar.gz", "tar.gz"),
      ("macos", "x86_64", "darwin_amd64.tar.gz", "tar.gz"),
      ("macos", "aarch64", "darwin_arm64.tar.gz", "tar.gz"),
      ("windows", "x86_64", "windows_amd64.tar.gz", "tar.gz"),
      ("windows", "aarch64", "windows_arm64.tar.gz", "tar.gz"),
    ]
    let slices = goJsonnetInterfacePackage().tarballProvisioning
    check slices.len == Published.len
    for (os, cpu, asset, archiveType) in Published:
      checkpoint(os & "-" & cpu)
      let hits = slices.filterIt(it.os == os and it.cpu == cpu)
      check hits.len == 1
      if hits.len == 1:
        check hits[0].url == Base & asset
        check hits[0].archiveType == archiveType
