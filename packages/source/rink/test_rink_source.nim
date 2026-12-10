## The `rink` from-source recipe.
##
## Pins the crate, the library wiring (the catalog's OpenSSL, the bundled
## libcurl and zlib), the vendored closure, and agreement with the `rink`
## interface on the version and the command.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ../../interfaces/rink/repro as rinkInterface
import ../source_recipe_paths
import ./repro

proc cargoActions(): seq[BuildActionDef] =
  ## The cargo invocations the recipe's build registers.
  for action in registeredBuildActions():
    if action.call.packageName == "cargo":
      result.add(action)

proc argValue(call: PublicCliCall; name: string): string =
  for arg in call.arguments:
    if arg.name == name:
      return arg.encodedValue
  ""

proc envValue(action: BuildActionDef; key: string): string =
  for (k, v) in action.env:
    if k == key:
      return v
  ""

suite "rink source recipe":
  test "fetches the rink 0.9.0 crate by its crates.io digest":
    let versions = registeredVersions("rinkSource")
    check versions.len == 1
    check versions[0].version == "0.9.0"
    check versions[0].sourceRevision == "v0.9.0"
    check versions[0].sourceUrl == RinkCrateUrl
    check versions[0].sourceRepository == RinkSourceRepository

    let spec = registeredFetchSpec("rinkSource")
    check spec.kind == dfkTarball
    check spec.url == "https://static.crates.io/crates/rink/rink-0.9.0.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "66f39a05f5460146d08c203319f8c5e6b3137f61b3c06c94d45b5d5737dc4898"
    check spec.extractStrip == 1

  test "builds and runs against the catalog's OpenSSL":
    check registeredAuthoredNativeBuildDeps("rinkSource") ==
      @["cargo >=1.92", "rustc >=1.92", "gcc >=11"]
    check registeredBuildDeps("rinkSource") == @["openssl >=3.0"]
    check registeredRuntimeDeps("rinkSource") == @["openssl >=3.0"]

  test "compiles the bundled libcurl and zlib, and links OpenSSL from its sibling":
    resetBuildActionRegistry()
    buildRinkSourcePackage()
    let actions = cargoActions()
    # The compile and the install resolve features alike, or the install
    # would rebuild against a different libcurl.
    check actions.len == 2
    for action in actions:
      check action.call.argValue("features") == "curl/static-curl"
      check action.envValue("OPENSSL_DIR") ==
        sourcePackageInstallPath("openssl", "usr")
      check action.envValue("OPENSSL_NO_VENDOR") == "1"
      check action.envValue("LIBZ_SYS_STATIC") == "1"

  test "publishes the rink command":
    let artifacts = registeredArtifacts("rinkSource")
    check artifacts.mapIt(it.artifactName) == @["rink"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "rinkSource"

suite "rink interface and source recipe agree":
  proc rinkInterfaceDef(): PackageDef =
    let hits = registeredPackages().filterIt(it.packageName == "rink")
    doAssert hits.len == 1
    hits[0]

  test "the interface pins the Linux x86_64 release zip of the same version":
    let slices = rinkInterfaceDef().tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.url == "https://github.com/tiffany352/rink-rs/releases/" &
      "download/v0.9.0/Rink.CLI.Linux.zip"
    check slice.sha256 ==
      "35a96740039ba1cbb56bcd341b7502eb6b5bf4ee93158cca230fe54955a84105"
    check slice.archiveType == "zip"
    check slice.stripComponents == 0
    check slice.cpu == "x86_64"
    check slice.os == "linux"
    check slice.packageId == "rink@" & RinkVersion
    check slice.lockIdentity == "tarball:rink@" & RinkVersion &
      ":linux-x86_64:sha256:" & slice.sha256

  test "both realizations publish the same command":
    let slice = rinkInterfaceDef().tarballProvisioning[0]
    check slice.executablePath == "rink"
    check registeredArtifacts("rinkSource")[0].artifactName ==
      slice.executablePath

suite "rink vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # 141: every package of the Cargo.lock the 0.9.0 crate ships, less the
    # crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 141

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure, and the library is":
    let plan = parseVendorManifest(readFile(manifestPath))
    check not plan.anyIt(it.name == "rink")
    check plan.anyIt(it.name == "rink-core" and it.version == RinkVersion)

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the ones documented":
    # Names are read from the download URL: `curl-sys` is versioned
    # `0.4.72+curl-8.6.0`, and the `-` in that build metadata makes the
    # directory name split at the wrong place.
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(
      it.url.split('/')[^2])
    for sys in ["curl-sys", "libz-sys", "openssl-sys"]:
      check sys in names
    # No vendored OpenSSL source is pinned, so `openssl-sys` can only link
    # the sibling recipe's.
    check "openssl-src" notin names
