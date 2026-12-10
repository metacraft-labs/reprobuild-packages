## The `hurl` from-source recipe: the newest release the catalog's Rust can
## build, linking the catalog's libcurl, libxml2, OpenSSL and zlib.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/hurl/repro as hurlInterface

suite "hurl interface":
  test "the release archive is the version the recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "hurl")
    check hits.len == 1
    let slices = hits[0].tarballProvisioning
    check slices.len == 1
    for slice in slices:
      check slice.os == "linux"
      check slice.cpu == "x86_64"
      check slice.url ==
        "https://github.com/Orange-OpenSource/hurl/releases/download/" &
        HurlVersion & "/hurl-" & HurlVersion &
        "-x86_64-unknown-linux-gnu.tar.gz"
      # `hurl-<version>-<target>/bin/hurl` inside the archive.
      check slice.stripComponents == 1
      check slice.executablePath == "bin/hurl"
      check slice.packageId == "hurl@" & HurlVersion
      check slice.detail.version == HurlVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:hurl@" & HurlVersion &
        ":linux-x86_64:sha256:" & slice.sha256

  test "the Nix route follows the catalog's nixpkgs pin":
    let hits = registeredPackages().filterIt(it.packageName == "hurl")
    check hits.len == 1
    check hits[0].nixProvisioning.len == 1
    check hits[0].nixProvisioning[0].selector == "nixpkgs#hurl"
    check hits[0].nixProvisioning[0].executablePath == "bin/hurl"
    check hits[0].nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

suite "hurl source recipe":
  test "fetches the hurl 8.0.1 crate and publishes the hurl command":
    let spec = registeredFetchSpec("hurlSource")
    check spec.url == "https://static.crates.io/crates/hurl/hurl-8.0.1.crate"
    check spec.hashHex == HurlCrateSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("hurlSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "hurl"
    check artifacts[0].kind == dakExecutable

  test "asks for the catalog's Rust 1.97 release, not its 1.94 default":
    # 8.0.1 declares rust-version 1.95.0 (8.1.0 declares 1.99.1, which no
    # catalog release satisfies).
    check HurlVersion == "8.0.1"
    let deps = registeredNativeBuildDeps("hurlSource")
    var cargo, rustc = false
    for dep in deps:
      if dep.startsWith("cargo"):
        cargo = true
        check dep.contains(">=1.95")
      if dep.startsWith("rustc"):
        rustc = true
        check dep.contains(">=1.95")
    check cargo
    check rustc

  test "declares the tools the sys crates' build scripts run":
    let deps = registeredNativeBuildDeps("hurlSource")
    check deps.anyIt(it.startsWith("gcc"))
    # The capability, never its pkgconf provider.
    check deps.anyIt(it == "pkg-config")
    check not deps.anyIt(it.startsWith("pkgconf"))
    # bindgen loads the library, which the `clang` driver does not carry.
    check deps.anyIt(it == "libclang")

  test "links the four catalog libraries and needs them at run time":
    let build = registeredBuildDeps("hurlSource")
    let runtime = registeredRuntimeDeps("hurlSource")
    for lib in ["curl", "libxml2", "openssl", "zlib"]:
      check build.anyIt(it.startsWith(lib))
      check runtime.anyIt(it.startsWith(lib))
    check HurlLinkedRecipes == ["curl", "libxml2", "openssl", "zlib"]

  test "pkg-config looks in the catalog's install mirrors only":
    var env: seq[(string, string)]
    for (k, v) in hurlBuildEnv():
      env.add((k, v))
    let keys = env.mapIt(it[0])
    # LIBDIR, not PATH: PATH would append the host's default directories,
    # where a host libcurl could stand in for the catalog's.
    check "PKG_CONFIG_LIBDIR" in keys
    check "PKG_CONFIG_PATH" notin keys
    for (k, v) in env:
      if k == "PKG_CONFIG_LIBDIR":
        let dirs = v.split(':')
        check dirs.len == 8
        for dir in dirs:
          check dir.endsWith("pkgconfig")
          check not dir.startsWith("/usr")
        for recipe in HurlLinkedRecipes:
          check dirs.anyIt(it.contains(recipe))
      if k == "OPENSSL_NO_VENDOR":
        check v == "1"
    check "OPENSSL_DIR" in keys

  test "OpenSSL is linked, not compiled into the executable":
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"): code.add(line & "\n")
    check "features =" notin code
    check "OPENSSL_STATIC" notin code

suite "hurl vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock file's":
    # 187 crates.io packages in the Cargo.lock hurl 8.0.1 ships; the lock's
    # 188th entry is the crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 187

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure, its core library is":
    let plan = parseVendorManifest(readFile(manifestPath))
    check not plan.anyIt(it.name == "hurl")
    check plan.anyIt(it.name == "hurl_core" and it.version == "8.0.1")

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that bind C libraries are the documented ones":
    let plan = parseVendorManifest(readFile(manifestPath))
    # The crate's name from its download URL
    # (`.../crates/<name>/<name>-<version>.crate`): the manifest's
    # directory name cannot be split at a dash when the version's build
    # metadata has one, as curl-sys's `0.4.87+curl-8.19.0` does.
    let names = plan.mapIt(it.url.split('/')[^2])
    check "curl-sys-0.4.87+curl-8.19.0" in plan.mapIt(it.directoryName)
    for present in ["curl-sys", "libxml", "openssl-sys", "libz-sys",
                    "bindgen", "clang-sys"]:
      check present in names
    # Vendored but never compiled: only hurl's `static-openssl` feature,
    # which this recipe leaves off, reaches it.
    check "openssl-src" in names
    # No TLS or crypto implementation of its own.
    for absent in ["ring", "aws-lc-sys", "rustls"]:
      check absent notin names
