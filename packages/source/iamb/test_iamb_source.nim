## The `iamb` from-source recipe.
##
## What a bump has to move together: the crate digest, the Rust floor the
## crate's `rust-version` sets, the vendored closure generated from the
## crate's own `Cargo.lock`, and the commit the version stamp names. Each
## is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "iamb source recipe":
  test "fetches the crates.io crate at its published checksum":
    let spec = registeredFetchSpec("iambSource")
    check spec.url ==
      "https://static.crates.io/crates/iamb/iamb-0.13.1.crate"
    check spec.url == IambCrateUrl
    # The `cksum` of iamb 0.13.1 in the crates.io index.
    check spec.hashHex ==
      "5ba93cc38cac9d8cb5026370be671378dcfa06ab3759794d18053ee184de4a35"
    check spec.hashHex == IambCrateSha256
    # A `.crate` wraps its files in one `iamb-0.13.1/` directory.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("iambSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "iambSource"
    check artifacts[0].artifactName == "iamb"
    check artifacts[0].kind == dakExecutable

  test "asks for the Rust the crate declares":
    # `rust-version = "1.96"`: an older cargo refuses the crate.
    let deps = registeredNativeBuildDeps("iambSource")
    check "cargo >=1.96" in deps
    check "rustc >=1.96" in deps

  test "declares the C toolchain only where cc would use it":
    let deps = registeredNativeBuildDeps("iambSource")
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "names no competing driver and no library the build does not link":
    # The from-source-cargo convention declines a recipe that also names
    # cmake, meson, autotools or make. SQLite and AWS-LC are compiled from
    # the crates' bundled sources, and nothing in the closure uses OpenSSL.
    let deps = registeredNativeBuildDeps("iambSource")
    for absent in ["cmake", "meson", "autoconf", "automake", "libtool",
        "make", "openssl", "sqlite", "pkg-config", "nasm", "perl", "clang"]:
      check not deps.anyIt(it.startsWith(absent))

  test "stamps the tag's commit and keeps AWS-LC bundled":
    check ("VERGEN_GIT_SHA", "27d14da212126d17bc34b82bda0b765c6aafdfc2") in
      IambBuildEnv
    check IambTagCommit == "27d14da212126d17bc34b82bda0b765c6aafdfc2"
    check ("AWS_LC_SYS_USE_SYSTEM", "0") in IambBuildEnv

suite "iamb vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # 775 packages in the crate's Cargo.lock, less iamb itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 774

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate itself is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "iamb"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the C-compiling crates are the documented ones":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for crate in ["libsqlite3-sys", "aws-lc-sys", "aws-lc-rs", "blake3",
        "vergen-gitcl"]:
      check crate in names
    # TLS is rustls on aws-lc-rs: no OpenSSL binding anywhere.
    for crate in ["openssl-sys", "openssl", "native-tls"]:
      check crate notin names
