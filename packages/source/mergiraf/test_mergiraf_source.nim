## The `mergiraf` from-source recipe: the tree-sitter merge driver, its 45
## C grammars compiled with `-fno-strict-aliasing`.

import std/[os, sequtils, sets, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

proc crateName(url: string): string =
  ## The crate's name, from its download URL
  ## (`.../crates/<name>/<name>-<version>.crate`). The directory name cannot
  ## give it back when the version itself contains a dash, as
  ## `curl-sys-0.4.91+curl-8.22.0` does.
  url.split('/')[^2]

suite "mergiraf source recipe":
  test "fetches the 0.20.0 crate from crates.io":
    let spec = registeredFetchSpec("mergirafSource")
    check spec.url ==
      "https://static.crates.io/crates/mergiraf/mergiraf-0.20.0.crate"
    check spec.hashHex == MergirafCrateSha256
    check spec.extractStrip == 1
    let versions = registeredVersions("mergirafSource")
    check versions.len == 1
    check versions[0].version == MergirafVersion
    check versions[0].sourceRevision == "v" & MergirafVersion

  test "realizes the version the release-archive arm fetches":
    # Two realizations of one package: the interface's Linux archive and
    # this build must not drift apart.
    let iface = readFile(currentSourcePath.parentDir.parentDir.parentDir /
      "interfaces" / "mergiraf" / "repro.nim")
    check ("MergirafVersion = \"" & MergirafVersion & "\"") in iface

  test "publishes the mergiraf command":
    let artifacts = registeredArtifacts("mergirafSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "mergiraf"
    check artifacts[0].kind == dakExecutable

  test "compiles the grammars with -fno-strict-aliasing":
    # Their old tree_sitter/array.h is miscompiled by GCC 16 otherwise
    # (upstream issue 761); Nixpkgs sets the same flag.
    check ("CFLAGS", "-fno-strict-aliasing") in MergirafEnv

  test "declares a C compiler and nothing else native":
    let deps = registeredNativeBuildDeps("mergirafSource") &
      registeredBuildDeps("mergirafSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))
    for absent in ["clang", "cmake", "pkg-config", "openssl", "zlib"]:
      check not deps.anyIt(it.startsWith(absent))

  test "runs git at run time":
    check registeredRuntimeDeps("mergirafSource").anyIt(it.startsWith("git"))

suite "mergiraf vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # The crate's Cargo.lock has 202 crates.io entries besides mergiraf.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 202

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.url.endsWith("/" & entry.directoryName & ".crate")
      check entry.directoryName.startsWith(crateName(entry.url) & "-")
      check crateName(entry.url) != "mergiraf"

  test "no crate appears twice":
    var seen = initHashSet[string]()
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.incl(entry.directoryName)

  test "the runtime and 45 grammars are the C the build compiles":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(crateName(it.url))
    check "tree-sitter" in names
    let grammars = names.filterIt(it.startsWith("tree-sitter-") and
      it != "tree-sitter-language")
    check grammars.len == 45
    for absent in ["openssl-sys", "libz-sys", "libgit2-sys", "cmake", "bindgen"]:
      check absent notin names
