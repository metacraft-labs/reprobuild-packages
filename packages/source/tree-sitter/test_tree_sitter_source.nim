## The `tree-sitter` from-source recipe: the `tree-sitter-cli` crate that
## realizes the standard library's `tree-sitter` interface, its one build
## option, the libclang its default build needs, and the shape of its
## vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "tree-sitter source recipe":
  test "fetches the tree-sitter-cli crate and publishes the tree-sitter command":
    let spec = registeredFetchSpec("treeSitterSource")
    check spec.url == "https://static.crates.io/crates/tree-sitter-cli/" &
      "tree-sitter-cli-0.27.2.crate"
    check spec.url == TreeSitterCrateUrl
    check spec.hashHex == TreeSitterCrateSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("treeSitterSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "treeSitterSource"
    # The interface's executable is `tree-sitter`, not the crate's name.
    check artifacts[0].artifactName == "tree-sitter"
    check artifacts[0].kind == dakExecutable

  test "the default build keeps upstream's QuickJS feature":
    check readConfigurable[bool](TreeSitterWithQuickJsKey) == true
    check treeSitterNoDefaultFeatures(withQuickJs = true) == false

  test "withQuickJs off drops the default features, wasm is never requested":
    check treeSitterNoDefaultFeatures(withQuickJs = false) == true

  test "declares libclang for bindgen, and the C compiler":
    let deps = registeredNativeBuildDeps("treeSitterSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    check deps.anyIt(it == "libclang" or it.startsWith("libclang "))

  test "claims nothing only the wasm or web builds would need":
    let deps = registeredNativeBuildDeps("treeSitterSource")
    for absent in ["wasmtime", "emscripten", "binaryen", "cmake", "node"]:
      check not deps.anyIt(it.startsWith(absent))

suite "tree-sitter vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 278

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the CLI crate is not in its own closure, the library crates are":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "tree-sitter-cli" notin names
    for sibling in ["tree-sitter", "tree-sitter-generate", "tree-sitter-loader",
                    "tree-sitter-highlight", "tree-sitter-tags"]:
      check sibling in names

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates behind libclang and the C compiler are the ones documented":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "rquickjs-sys" in names
    check "bindgen" in names
    check "clang-sys" in names
    check "cc" in names
