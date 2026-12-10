## The `erdtree` from-source recipe.
##
## The crate is `erdtree` and the command is `erd`, so the first case pins
## both names: a rename on either side cannot pass silently.
##
## The vendored closure is pinned URLs and digests nobody reviews line by
## line, so what is asserted about it is its shape and internal
## consistency; a manifest that passes and is still wrong fails at the
## first build, where every entry is checked against its digest.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/erdtree/repro" as erdtreeInterface

suite "erdtree source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("erdtreeSource")
    check spec.url ==
      "https://static.crates.io/crates/erdtree/erdtree-3.1.2.crate"
    check spec.url == ErdtreeCrateUrl
    check spec.hashHex == ErdtreeCrateSha256
    check spec.hashHex.len == 64
    # A `.crate` wraps its tree in one `erdtree-3.1.2/` directory.
    check spec.extractStrip == 1

  test "records the version and the upstream tag":
    let versions = registeredVersions("erdtreeSource")
    check versions.len == 1
    check versions[0].version == "3.1.2"
    check versions[0].sourceRevision == "v3.1.2"

  test "publishes the `erd` command and nothing else":
    let artifacts = registeredArtifacts("erdtreeSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "erd"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the linker driver, nothing else":
    # rustc links through `cc` from PATH, and an action's PATH holds only
    # what the recipe declares, so `gcc` is needed even for pure Rust.
    check registeredAuthoredNativeBuildDeps("erdtreeSource") ==
      @ErdtreeNativeBuildDeps
    let deps = registeredNativeBuildDeps("erdtreeSource")
    for absent in ["cmake", "nasm", "perl", "clang", "pkg-config", "openssl"]:
      check not deps.anyIt(it.startsWith(absent))

suite "erdtree vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the crate's lockfile":
    # Every `[[package]]` of the crate's own Cargo.lock except the crate
    # itself. A count that moved without the version moving would mean the
    # pin and the closure had come apart.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 137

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
      check entry.name != "erdtree"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the C-building crates are the ones documented, none for Linux":
    # `cc` is locked for `cxx`/`link-cplusplus` (under
    # `iana-time-zone-haiku`) and `errno-dragonfly`, which build on Haiku
    # and DragonFly BSD only. A new `*-sys` crate here would need its C
    # toolchain or library declared.
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "cc" in names
    for crateName in ["openssl-sys", "libgit2-sys", "libz-sys", "zstd-sys",
                      "tikv-jemalloc-sys", "libmimalloc-sys", "ring"]:
      check crateName notin names

suite "erdtree interface":
  # The release assets the interface pins, one per platform upstream
  # publishes and the catalog takes. A slice whose URL names one platform
  # and whose `os`/`cpu` claim another would pass every shape check, so the
  # mapping is spelled out here.
  const Base = "https://github.com/solidiquis/erdtree/releases/download/v3.1.2/erd-v3.1.2-"
  const Published = [
    ("linux", "x86_64", "x86_64-unknown-linux-musl.tar.gz", "tar.gz", "erd"),
    ("linux", "aarch64", "aarch64-unknown-linux-musl.tar.gz", "tar.gz", "erd"),
    ("macos", "x86_64", "x86_64-apple-darwin.tar.gz", "tar.gz", "erd"),
    ("macos", "aarch64", "aarch64-apple-darwin.tar.gz", "tar.gz", "erd"),
    ("windows", "x86_64", "x86_64-pc-windows-msvc.exe", "raw", "erd.exe"),
  ]

  proc interfaceNamed(name: string): PackageDef =
    let hits = registeredPackages().filterIt(it.packageName == name)
    doAssert hits.len == 1, "expected exactly one interface named " & name &
      ", found " & $hits.len
    hits[0]

  test "one slice per published platform, and only those":
    let slices = interfaceNamed("erdtree").tarballProvisioning
    check slices.len == Published.len
    for (os, cpu, asset, archiveType, exe) in Published:
      checkpoint(os & "-" & cpu)
      let hits = slices.filterIt(it.os == os and it.cpu == cpu)
      check hits.len == 1
      if hits.len == 1:
        check hits[0].url == Base & asset
        check hits[0].archiveType == archiveType
        check hits[0].executablePath == exe
        # The tarballs hold `erd` at their root; the Windows asset is a
        # bare `.exe`.
        check hits[0].stripComponents == 0

  test "every slice's identity agrees with its platform, digest and version":
    for slice in interfaceNamed("erdtree").tarballProvisioning:
      checkpoint(slice.url)
      check slice.sha256.len == 64
      check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
      check slice.packageId == "erdtree@" & ErdtreeVersion
      check slice.lockIdentity == "tarball:erdtree@" & ErdtreeVersion &
        ":" & slice.os & "-" & slice.cpu & ":sha256:" & slice.sha256
      # The engine offers an arm with no `version` to unranged uses only.
      check slice.detail.version == ErdtreeVersion

  test "Linux x86_64 is the static build":
    let linux = interfaceNamed("erdtree").tarballProvisioning.filterIt(
      it.os == "linux" and it.cpu == "x86_64")
    check linux.len == 1
    if linux.len == 1:
      check linux[0].url.contains("-unknown-linux-musl.")
