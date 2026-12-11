## The `jid` from-source recipe, and its agreement with the release archives
## `packages/interfaces/jid` realizes the same package from.
##
## Read back below: the source pin, the Go floor, and the flags, which have
## to match upstream's release build for both realizations to be the same
## program.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/jid/repro as jidInterface

proc jidInterfacePackage(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "jid")
  doAssert hits.len == 1, "expected one interface named jid, found " &
    $hits.len
  hits[0]

suite "jid source recipe":
  test "pins the tag archive":
    let spec = registeredFetchSpec("jidSource")
    check spec.url ==
      "https://github.com/simeji/jid/archive/refs/tags/v1.1.3.tar.gz"
    check spec.url == JidSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "5d1092316e13eb3029a76ffd749cf1ad8642511fe3762f00635feea32d24b7d1"
    check spec.hashHex == JidSourceSha256
    # A GitHub tag archive wraps its tree in one `jid-1.1.3/` directory.
    check spec.extractStrip == 1
    check JidCommit.len == 40

  test "records the version it fetches":
    let versions = registeredVersions("jidSource")
    check versions.len == 1
    check versions[0].version == JidVersion
    check JidVersion == "1.1.3"
    check ("/v" & JidVersion & ".tar.gz") in registeredFetchSpec("jidSource").url

  test "publishes the single command jid":
    let artifacts = registeredArtifacts("jidSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "jidSource"
    check artifacts[0].artifactName == "jid"
    check artifacts[0].kind == dakExecutable

  test "asks for the catalog's Go floor, and no C toolchain":
    var sawGo = false
    for dep in registeredNativeBuildDeps("jidSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod's `go 1.20` is a language floor; the recipe asks for 1.26
        # so tarball mode never picks an out-of-support Go.
        check dep == "go >=1.26"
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
    check JidMainPackage == "./cmd/jid"
    check JidLdflags == "-s -w"
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"):
        code.add(line & "\n")
    # Pure Go: neither cgo nor static cgo through zig.
    check "cgo = true" notin code
    check "staticCgo = true" notin code
    check "binaryName = \"jid\"" in code

suite "jid interface and source recipe agree":
  test "the archives publish the same command":
    let pkg = jidInterfacePackage()
    check pkg.tarballProvisioning.len == 6
    for slice in pkg.tarballProvisioning:
      # Each zip holds the bare executable at its root.
      check slice.stripComponents == 0
      if slice.os == "windows":
        check slice.executablePath == "jid.exe"
      else:
        check slice.executablePath == "jid"
    for slice in pkg.nixProvisioning:
      check slice.executablePath == "bin/jid"

  test "the archives realize the version the recipe builds":
    let pkg = jidInterfacePackage()
    for slice in pkg.tarballProvisioning:
      check slice.packageId == "jid@" & JidVersion
      # Every arm declares the version it realizes; a ranged `uses:` can
      # select only an arm that does.
      check slice.detail.version == JidVersion
      check slice.url.startsWith(
        "https://github.com/simeji/jid/releases/download/v" & JidVersion &
        "/jid_")
      check slice.lockIdentity.startsWith("tarball:jid@" & JidVersion & ":" &
        slice.os & "-" & slice.cpu & ":sha256:")

  test "every archive is pinned by a SHA-256":
    let pkg = jidInterfacePackage()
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
      "https://github.com/simeji/jid/releases/download/v1.1.3/jid_"
    const Published = [
      ("linux", "x86_64", "linux_amd64.zip", "zip"),
      ("linux", "aarch64", "linux_arm64.zip", "zip"),
      ("macos", "x86_64", "darwin_amd64.zip", "zip"),
      ("macos", "aarch64", "darwin_arm64.zip", "zip"),
      ("windows", "x86_64", "windows_amd64.zip", "zip"),
      ("windows", "aarch64", "windows_arm64.zip", "zip"),
    ]
    let slices = jidInterfacePackage().tarballProvisioning
    check slices.len == Published.len
    for (os, cpu, asset, archiveType) in Published:
      checkpoint(os & "-" & cpu)
      let hits = slices.filterIt(it.os == os and it.cpu == cpu)
      check hits.len == 1
      if hits.len == 1:
        check hits[0].url == Base & asset
        check hits[0].archiveType == archiveType
