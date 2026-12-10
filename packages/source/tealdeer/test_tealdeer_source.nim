## The `tealdeer` from-source recipe: the pinned crate, the `tldr`
## command, the declared toolchain, the TLS options and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "tealdeer source recipe":
  test "pins the crates.io crate":
    let spec = registeredFetchSpec("tealdeerSource")
    check spec.url ==
      "https://static.crates.io/crates/tealdeer/tealdeer-1.9.1.crate"
    check spec.hashHex == TealdeerCrateSha256
    check spec.extractStrip == 1

  test "publishes the tldr command":
    let artifacts = registeredArtifacts("tealdeerSource")
    check artifacts.mapIt(it.artifactName) == @["tldr"]
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain at the crate's rust-version":
    let deps = registeredNativeBuildDeps("tealdeerSource")
    check "cargo >=1.88" in deps
    check "rustc >=1.88" in deps
    check deps.anyIt(it.startsWith("gcc"))

  test "needs no OpenSSL":
    let deps = registeredNativeBuildDeps("tealdeerSource") &
      registeredBuildDeps("tealdeerSource")
    for absent in ["openssl", "pkg-config", "pkgconf", "cmake", "make"]:
      check not deps.anyIt(it.startsWith(absent))

suite "tealdeer TLS options":
  test "the configurables are registered with Nixpkgs's defaults":
    check TealdeerNativeRootsConfigKey in registeredConfigKeys()
    check TealdeerWebpkiRootsConfigKey in registeredConfigKeys()
    check TealdeerLoggingConfigKey in registeredConfigKeys()
    check tealdeerFeaturesRequested() == @["rustls-with-native-roots"]

  test "no option selects OpenSSL":
    for native in [false, true]:
      for webpki in [false, true]:
        if native or webpki:
          let features = tealdeerCargoFeatures(native, webpki, true)
          check "native-tls" notin features
          check features.allIt(it.startsWith("rustls-") or it == "logging")

  test "a build with no root store is refused":
    expect ValueError:
      discard tealdeerCargoFeatures(nativeRoots = false, webpkiRoots = false)

  test "overriding webpkiRoots adds the compiled-in roots":
    setConfigurable[bool](TealdeerWebpkiRootsConfigKey, true)
    try:
      check tealdeerFeaturesRequested() ==
        @["rustls-with-native-roots", "rustls-with-webpki-roots"]
    finally:
      resetConfigurable(TealdeerWebpkiRootsConfigKey)
    check tealdeerFeaturesRequested() == @["rustls-with-native-roots"]

suite "tealdeer vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 173 lock entries less tealdeer itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 172

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version
      check entry.name != "tealdeer"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "ring is the TLS crypto, not aws-lc":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "ring" in names
    check "rustls" in names
    check "aws-lc-sys" notin names
