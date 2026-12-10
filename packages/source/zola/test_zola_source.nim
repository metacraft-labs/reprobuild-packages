## The `zola` from-source recipe: a `git archive` of the release commit,
## its optional search tokenizers as configuration values, and the vendored
## closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "zola source recipe":
  test "fetches a git archive of the release commit":
    let spec = registeredFetchSpec("zolaSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/getzola/zola.git"
    # A commit id, not the tag: the fetch then asks for exactly that
    # object, and a moved tag cannot change what is archived.
    check spec.gitRevision == ZolaCommit
    check spec.gitRevision.len == 40
    check spec.gitRevision.allIt(it in {'0' .. '9', 'a' .. 'f'})
    check spec.hashHex == ZolaArchiveSha256
    # `git archive` has no top-level directory to strip.
    check spec.extractStrip == 0

  test "publishes the zola command":
    let artifacts = registeredArtifacts("zolaSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "zolaSource"
    check artifacts[0].artifactName == "zola"
    check artifacts[0].kind == dakExecutable

  test "realizes the version the interface's archive fetches":
    check ZolaVersion == "0.23.6"
    let interfaceSource = readFile(currentSourcePath.parentDir.parentDir
      .parentDir / "interfaces" / "zola" / "repro.nim")
    check "ZolaVersion = \"" & ZolaVersion & "\"" in interfaceSource

  test "declares the Rust toolchain and the C compiler, and no OpenSSL":
    let native = registeredNativeBuildDeps("zolaSource")
    check native.anyIt(it.startsWith("cargo"))
    check native.anyIt(it.startsWith("rustc"))
    check native.anyIt(it.startsWith("gcc"))
    for absent in ["cmake", "go", "meson", "nasm"]:
      check not native.anyIt(it.startsWith(absent & " ") or it == absent)
    # The vendor step's `tar` execs `gzip` for every `.crate`; a git-archive
    # source does not bring them in through its fetch the way a crates.io
    # source does, and without them the vendor step fails before cargo runs.
    check native.anyIt(it == "tar" or it.startsWith("tar "))
    check native.anyIt(it == "gzip" or it.startsWith("gzip "))
    # TLS is rustls; nothing links OpenSSL.
    check not registeredBuildDeps("zolaSource").anyIt(it.startsWith("openssl"))

  test "the default feature set is upstream's (empty)":
    check not readConfigurable[bool](IndexingZhConfigKey)
    check not readConfigurable[bool](IndexingJaConfigKey)
    check zolaFeatures(false, false).len == 0

  test "each configuration value adds exactly its feature":
    check zolaFeatures(true, false) == @["indexing-zh"]
    check zolaFeatures(false, true) == @["indexing-ja"]
    check zolaFeatures(true, true) == @["indexing-zh", "indexing-ja"]

suite "zola vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # 665: every registry package of the release's Cargo.lock; the
    # workspace's own crates (`components/*`) are not fetched.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 665

  test "every entry is a full crates.io pin, once":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version
      check entry.name != "zola"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "TLS is rustls on aws-lc, with no OpenSSL":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "rustls" in names
    check "aws-lc-sys" in names
    check "openssl-sys" notin names

  test "the crates that compile C are the documented ones":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for cBearing in ["aws-lc-sys", "ring", "libwebp-sys", "onig_sys",
                     "zstd-sys", "alloca"]:
      check cBearing in names
