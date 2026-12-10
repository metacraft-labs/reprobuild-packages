## The `viu` from-source recipe.
##
## Pins the crate and its digest, the option mapping that mirrors nixpkgs'
## `withSixel`, and the vendored closure, so a version bump, a feature that
## starts linking a C library or a stale manifest fails here rather than in
## a build.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/viu/repro as viuInterface

suite "viu source recipe":
  test "fetches the viu 1.6.1 crate at the crates.io digest":
    let spec = registeredFetchSpec("viuSource")
    check spec.url == "https://static.crates.io/crates/viu/viu-1.6.1.crate"
    check spec.hashHex == ViuCrateSha256
    check spec.hashHex ==
      "3b8a8c6078f4f850a46ffe7b29605567c9155fa1a2b314af85a8c65a39e6898e"
    check spec.extractStrip == 1

  test "publishes the viu command":
    let artifacts = registeredArtifacts("viuSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "viu"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain the closure needs and a linker driver":
    let deps = registeredNativeBuildDeps("viuSource")
    check "cargo >=1.85" in deps
    check "rustc >=1.85" in deps
    check deps.anyIt(it.startsWith("gcc"))
    # The default closure compiles no C library and links none.
    for absent in ["pkg-config", "cmake", "nasm", "perl"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("viuSource").len == 0

  test "the defaults are nixpkgs': no sixel encoder":
    check ViuDefaults.withSixel == false
    check viuFeatures(ViuDefaults).len == 0

  test "withSixel selects the pure-Rust encoder, never libsixel":
    let features = viuFeatures(ViuOptions(withSixel: true))
    check features == @["icy_sixel"]
    # Upstream's `sixel` feature links libsixel, which the catalog lacks.
    check "sixel" notin features

suite "viu vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the generated one":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 162

  test "every entry is a crates.io archive with a digest":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version
      # The crate itself is the source, not a vendored dependency.
      check entry.name != "viu"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "libsixel's binding is locked but only an opt-in feature reaches it":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "sixel-sys" in names
    check "viuer" in names

suite "viu interface":
  test "the release archive is the version and the command this recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "viu")
    check hits.len == 1
    if hits.len == 1:
      let slices = hits[0].tarballProvisioning
      # Linux x86_64 only, the one platform pinned.
      check slices.len == 1
      if slices.len == 1:
        check slices[0].os == "linux"
        check slices[0].cpu == "x86_64"
        check slices[0].archiveType == "raw"
        check slices[0].executablePath == "viu"
        check slices[0].detail.version == ViuVersion
        check slices[0].sha256.len == 64
        check ("/v" & ViuVersion & "/") in slices[0].url
    let artifacts = registeredArtifacts("viuSource")
    check artifacts.len == 1
    if artifacts.len == 1:
      check artifacts[0].artifactName == "viu"
