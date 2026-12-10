## The `typst` from-source recipe.
##
## The crate is `typst-cli`, the command is `typst`, and the package
## interface this realizes is `typst`; the first case pins all three so a
## rename on either side cannot pass silently. The rest hold the feature
## set to the configuration values, the OpenSSL link to the catalog's
## recipe, and the vendored closure to the one that was generated.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "typst source recipe":
  test "fetches the typst-cli crate and publishes the typst command":
    let spec = registeredFetchSpec("typstSource")
    check spec.url ==
      "https://static.crates.io/crates/typst-cli/typst-cli-0.15.1.crate"
    check spec.hashHex == TypstCrateSha256
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("typstSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "typstSource"
    check artifacts[0].artifactName == "typst"
    check artifacts[0].kind == dakExecutable

  test "realizes the version the interface's archive fetches":
    check TypstVersion == "0.15.1"
    let interfaceSource = readFile(currentSourcePath.parentDir.parentDir
      .parentDir / "interfaces" / "typst" / "repro.nim")
    check "TypstVersion = \"" & TypstVersion & "\"" in interfaceSource

  test "declares the Rust toolchain, the C compiler and OpenSSL":
    let native = registeredNativeBuildDeps("typstSource")
    check native.anyIt(it.startsWith("cargo"))
    check native.anyIt(it.startsWith("rustc"))
    check native.anyIt(it.startsWith("gcc"))
    # The from-source-cargo convention declines a recipe that also names a
    # competing driver.
    for absent in ["go", "cmake", "meson", "nasm"]:
      check not native.anyIt(it.startsWith(absent & " ") or it == absent)

  test "the default features are upstream's defaults":
    check readConfigurable[bool](EmbeddedFontsConfigKey)
    check readConfigurable[bool](HttpServerConfigKey)
    check typstFeatures(true, true) == @["embedded-fonts", "http-server"]

  test "each configuration value removes exactly its feature":
    check typstFeatures(false, true) == @["http-server"]
    check typstFeatures(true, false) == @["embedded-fonts"]
    check typstFeatures(false, false).len == 0
    # Never selected: a packaged executable does not replace itself, and
    # the vendored OpenSSL would be a second, unreviewed OpenSSL build.
    for embeddedFonts in [false, true]:
      for httpServer in [false, true]:
        let features = typstFeatures(embeddedFonts, httpServer)
        check "self-update" notin features
        check "vendor-openssl" notin features

  test "links the catalog's OpenSSL statically and stamps the release commit":
    let env = typstEnv("/prefix/usr")
    check ("OPENSSL_NO_VENDOR", "1") in env
    check ("OPENSSL_DIR", "/prefix/usr") in env
    check ("OPENSSL_STATIC", "1") in env
    check ("TYPST_COMMIT_SHA", "9dfd3a08") in env
    check TypstCommit.len == 40
    check TypstCommit.startsWith("9dfd3a08")

suite "typst vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # 397: every registry package of the crate's Cargo.lock.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 397

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure, and no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name != "typst-cli"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the library crates are the release's own":
    let plan = parseVendorManifest(readFile(manifestPath))
    for name in ["typst", "typst-kit", "typst-utils"]:
      let hits = plan.filterIt(it.name == name)
      check hits.len == 1
      if hits.len == 1:
        check hits[0].version == TypstVersion

  test "the crates that need C are the documented ones":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "openssl-sys" in names
    check "psm" in names
