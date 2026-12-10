## Contract tests for the ouch source recipe.
##
## ouch is built from its crates.io release with the vendored closure in
## `cargo-vendor.manifest`. The cases below pin the crate, the feature set
## the header documents, and the claim that zstd is the only C compression
## library in the closure, compiled from the copy zstd-sys carries.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor

import ./repro
import ../../interfaces/ouch/repro as ouchInterface

suite "ouchSource source recipe":
  test "fetches the ouch crate from crates.io":
    let spec = registeredFetchSpec("ouchSource")
    check spec.url == OuchCrateUrl
    check spec.url == "https://static.crates.io/crates/ouch/ouch-0.8.3.crate"
    check spec.hashHex == OuchCrateSha256
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("ouchSource")
    check versions.len == 1
    check versions[0].version == OuchVersion
    check versions[0].sourceRevision == OuchVersion
    check versions[0].sourceRepository == OuchSourceRepository

  test "publishes the ouch command":
    let artifacts = registeredArtifacts("ouchSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "ouch"
    check artifacts[0].kind == dakExecutable

  test "builds with the catalog's Rust toolchain and a C compiler only":
    let native = registeredNativeBuildDeps("ouchSource")
    check "cargo >=1.93" in native
    check "rustc >=1.93" in native
    check native.anyIt(it.startsWith("gcc"))
    # bindgen is not run (the bzip3 feature is off), and zstd-sys compiles
    # its own zstd instead of asking pkg-config for one.
    for absent in ["clang", "llvm", "cmake", "nasm", "pkg-config"]:
      check not native.anyIt(it.startsWith(absent))
    check registeredBuildDeps("ouchSource").len == 0

  test "starts from no default features, as nixpkgs does":
    check ouchFeatures() == @["use_zlib", "use_zstd_thin"]
    check "unrar" notin ouchFeatures()
    check "bzip3" notin ouchFeatures()
    # A single-threaded libzstd.a would make every .zst compression fail.
    check "zstd/pkg-config" notin ouchFeatures()
    check OuchUnrarKey == "package.ouchSource.unrar"
    check not OuchUnrarDefault

  test "the unrar option adds only the unrar feature":
    let withUnrar = ouchFeatures(unrar = true)
    check withUnrar == ouchFeatures() & @["unrar"]

suite "ouch vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock file's":
    # Cargo.lock of 0.8.3 lists 247 packages; ouch itself is the 247th.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 246

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "ouch"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "zstd is the only C compression library":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "zstd-sys" in names
    # zlib, bzip2 and xz are pure Rust in 0.8.3.
    check "zlib-rs" in names
    check "libbz2-rs-sys" in names
    check "lzma-rust2" in names
    for absent in ["libz-sys", "bzip2-sys", "lzma-sys"]:
      check absent notin names

suite "ouch release-archive realization":
  # The interface's archive arm and this recipe realize the same `ouch`.
  test "one Linux x86_64 arm, the same version and command as the recipe":
    let pkgs = registeredPackages().filterIt(it.packageName == "ouch")
    require pkgs.len == 1
    let slices = pkgs[0].tarballProvisioning
    require slices.len == 1
    let slice = slices[0]
    check slice.url == OuchSourceRepository & "/releases/download/" &
      OuchVersion & "/ouch-x86_64-unknown-linux-musl.tar.gz"
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.archiveType == "tar.gz"
    # The archive wraps its payload in `ouch-x86_64-unknown-linux-musl/`.
    check slice.stripComponents == 1
    check slice.executablePath == "ouch"
    # Without a version the arm would serve only unranged uses.
    check slice.detail.version == OuchVersion
    check slice.packageId == "ouch@" & OuchVersion
    check slice.sha256.len == 64
    check slice.lockIdentity == "tarball:ouch@" & OuchVersion &
      ":linux-x86_64:sha256:" & slice.sha256
