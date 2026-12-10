## The `mcfly` from-source recipe.
##
## What is worth pinning: the crates.io source and its digest, the single
## command, and the one C library in the closure. SQLite is compiled in
## from `libsqlite3-sys`'s bundled amalgamation, so the recipe needs a C
## compiler and must not grow a dependency on a system SQLite or on
## pkg-config, which the default feature set never consults.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "mcfly source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("mcflySource")
    check spec.url == McflyCrateUrl
    check spec.url ==
      "https://static.crates.io/crates/mcfly/mcfly-0.9.4.crate"
    check spec.hashHex == McflyCrateSha256
    check spec.hashHex ==
      "e616125d8210badeebcd7c9319ad014242e75cb144513868a6f735150addeced"
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("mcflySource")
    check artifacts.len == 1
    check artifacts[0].packageName == "mcflySource"
    check artifacts[0].artifactName == "mcfly"
    check artifacts[0].kind == dakExecutable

  test "declares cargo, rustc and the C compiler the bundled SQLite needs":
    let deps = registeredNativeBuildDeps("mcflySource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))

  test "does not ask for a system SQLite":
    # The default feature `sqlite-bundled` compiles SQLite in; a system
    # library or pkg-config here would be an input the build never reads.
    let deps = registeredNativeBuildDeps("mcflySource") &
      registeredBuildDeps("mcflySource")
    for absent in ["sqlite", "sqlite3", "pkg-config", "pkgconf"]:
      check not deps.anyIt(it.startsWith(absent))

suite "mcfly vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is upstream's lock":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 184

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "mcfly"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "SQLite comes from the bundled amalgamation, not OpenSSL or git":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "libsqlite3-sys" in names
    check "cc" in names
    check "openssl-sys" notin names
    check "libgit2-sys" notin names
