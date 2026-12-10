## The `websocat` from-source recipe: upstream's default features, with the
## catalog's OpenSSL linked statically.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/websocat/repro as websocatInterface

suite "websocat interface":
  test "the release executable is the version the recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "websocat")
    check hits.len == 1
    let slices = hits[0].tarballProvisioning
    check slices.len == 1
    for slice in slices:
      check slice.os == "linux"
      check slice.cpu == "x86_64"
      check slice.url == "https://github.com/vi/websocat/releases/download/" &
        "v" & WebsocatVersion & "/websocat.x86_64-unknown-linux-musl"
      # A bare executable: realize names the download after the command.
      check slice.archiveType == "raw"
      check slice.executablePath == "websocat"
      check slice.packageId == "websocat@" & WebsocatVersion
      check slice.detail.version == WebsocatVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:websocat@" & WebsocatVersion &
        ":linux-x86_64:sha256:" & slice.sha256

  test "the Nix route follows the catalog's nixpkgs pin":
    let hits = registeredPackages().filterIt(it.packageName == "websocat")
    check hits.len == 1
    check hits[0].nixProvisioning.len == 1
    check hits[0].nixProvisioning[0].selector == "nixpkgs#websocat"
    check hits[0].nixProvisioning[0].executablePath == "bin/websocat"
    check hits[0].nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

suite "websocat source recipe":
  test "fetches the websocat crate and publishes the websocat command":
    let spec = registeredFetchSpec("websocatSource")
    check spec.url ==
      "https://static.crates.io/crates/websocat/websocat-1.14.2.crate"
    check spec.hashHex == WebsocatCrateSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("websocatSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "websocat"
    check artifacts[0].kind == dakExecutable

  test "pins the latest stable release, not the 4.0 alphas":
    check WebsocatVersion == "1.14.2"

  test "links the sibling OpenSSL statically, never openssl-src":
    check registeredBuildDeps("websocatSource").anyIt(it.startsWith("openssl"))
    var env: seq[(string, string)]
    for (k, v) in websocatBuildEnv():
      env.add((k, v))
    check ("OPENSSL_NO_VENDOR", "1") in env
    check ("OPENSSL_STATIC", "1") in env
    var dir = ""
    for (k, v) in env:
      if k == "OPENSSL_DIR": dir = v
    check dir.len > 0
    check dir.endsWith("usr")
    check not dir.startsWith("/usr")
    # Static, so nothing is needed at run time beyond the C library.
    check registeredRuntimeDeps("websocatSource").len == 0
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"): code.add(line & "\n")
    check "vendored_openssl\"" notin code
    check "features =" notin code

  test "declares the Rust toolchain and the C compiler":
    let deps = registeredNativeBuildDeps("websocatSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))

suite "websocat vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock file's":
    # 222 crates.io packages in the Cargo.lock websocat 1.14.2 ships; the
    # lock's 223rd entry is the crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 222

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "websocat"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "TLS is native-tls on OpenSSL":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "native-tls" in names
    check "openssl-sys" in names
    # Vendored but never compiled: only `vendored_openssl` reaches it.
    check "openssl-src" in names
    for absent in ["ring", "rustls", "aws-lc-sys"]:
      check absent notin names
