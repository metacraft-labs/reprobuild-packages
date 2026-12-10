## The `dutree` from-source recipe.
##
## The crate, the command and the package share the name `dutree`.
##
## The vendored closure is pinned URLs and digests nobody reviews line by
## line, so what is asserted about it is its shape and internal
## consistency; a manifest that passes and is still wrong fails at the
## first build, where every entry is checked against its digest.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/dutree/repro" as dutreeInterface

suite "dutree source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("dutreeSource")
    check spec.url ==
      "https://static.crates.io/crates/dutree/dutree-0.2.18.crate"
    check spec.url == DutreeCrateUrl
    check spec.hashHex == DutreeCrateSha256
    check spec.hashHex.len == 64
    # A `.crate` wraps its tree in one `dutree-0.2.18/` directory.
    check spec.extractStrip == 1

  test "records the version and the upstream tag":
    let versions = registeredVersions("dutreeSource")
    check versions.len == 1
    check versions[0].version == "0.2.18"
    check versions[0].sourceRevision == "v0.2.18"

  test "publishes the `dutree` command and nothing else":
    let artifacts = registeredArtifacts("dutreeSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "dutree"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the linker driver, nothing else":
    # rustc links through `cc` from PATH, and an action's PATH holds only
    # what the recipe declares, so `gcc` is needed even for pure Rust.
    check registeredAuthoredNativeBuildDeps("dutreeSource") ==
      @DutreeNativeBuildDeps
    let deps = registeredNativeBuildDeps("dutreeSource")
    for absent in ["cmake", "nasm", "perl", "clang", "pkg-config", "openssl"]:
      check not deps.anyIt(it.startsWith(absent))

suite "dutree vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the crate's lockfile":
    # Every `[[package]]` of the crate's own Cargo.lock except the crate
    # itself. A count that moved without the version moving would mean the
    # pin and the closure had come apart.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 17

  test "every entry is a full crates.io pin":
    # The third column is `<crate>-<version>`. The reader splits it at the
    # last `-`, which misplaces a version whose build metadata has a hyphen
    # (wasi's `0.11.0+wasi-snapshot-preview1`), so the crate's name is taken
    # from the URL path rather than from `entry.name`.
    const Prefix = "https://static.crates.io/crates/"
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      checkpoint(entry.url)
      check entry.url.startsWith(Prefix)
      let crate = entry.url[Prefix.len .. ^1].split('/')[0]
      check entry.url == Prefix & crate & "/" & entry.directoryName & ".crate"
      check entry.directoryName.startsWith(crate & "-")
      check entry.sha256.len == 64
      check entry.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})

  test "the crate being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "dutree"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "no crate in the closure compiles C or links a system library":
    # The property that lets the recipe declare only the Rust toolchain
    # and the linker driver. A `*-sys` or `cc` crate appearing here would
    # need its C toolchain or library declared.
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for crateName in ["cc", "cmake", "pkg-config", "openssl-sys", "libgit2-sys",
                      "libz-sys", "zstd-sys", "tikv-jemalloc-sys",
                      "libmimalloc-sys", "ring"]:
      check crateName notin names

suite "dutree interface":
  test "the identity pins no binary archive":
    # Upstream published no executable for 0.2.18 (the last one is
    # 0.2.15's), so the source recipe is the only realization. An archive
    # arm appearing here would be pinning a different version.
    let hits = registeredPackages().filterIt(it.packageName == "dutree")
    check hits.len == 1
    if hits.len == 1:
      check hits[0].tarballProvisioning.len == 0
