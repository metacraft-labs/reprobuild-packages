## Taskwarrior, the command-line task manager, built from its upstream
## release tarball.
##
## Source: the `task-3.6.0.tar.gz` asset of upstream's v3.6.0 GitHub
## release, the latest stable release. The tarball carries the `libshared`
## and Corrosion submodules. Upstream publishes no checksum; the SHA-256
## below was computed over the bytes downloaded from the release asset.
## Built in the cloud sandbox (V2): `repro build` in path mode against the
## catalog's util-linux (libuuid), and the result's `task --version`
## printed 3.6.0.
##
## The Rust side: since 3.0 the task store is the `taskchampion` crate,
## bridged to C++ through `cxx` and built by Corrosion from CMake. Its
## closure, 338 crates, is pinned in `cargo-vendor.manifest` beside this
## file, generated from upstream's `Cargo.lock` with
## `tools/cargo_vendor_manifest.nim`; every digest is the one that lockfile
## records. The catalog's vendor step downloads and verifies them before
## CMake configures, and the CMake edges get a `CARGO_HOME` whose
## `config.toml` replaces crates.io with the vendored directory, so neither
## Corrosion's `cargo build --locked` nor its `cargo install cxxbridge-cmd`
## (the code generator `corrosion_add_cxxbridge` builds at the version the
## lockfile pins) reaches the network. Nixpkgs (`taskwarrior3`) does the same
## with `fetchCargoVendor` and `CARGO_HOME`.
##
## Corrosion: Nixpkgs builds against its own `corrosion` package
## (`SYSTEM_CORROSION`). The catalog has no Corrosion recipe, so the build
## uses the copy upstream ships in the tarball
## (`TASK_USE_CORROSION_SUBMODULE`), and `FETCHCONTENT_FULLY_DISCONNECTED`
## keeps FetchContent from trying to download it.
##
## Libraries: libuuid (from `util-linux`), as Nixpkgs and Spack declare.
## SQLite is the copy `libsqlite3-sys` bundles, which is upstream's default;
## Nixpkgs lists `sqlite` but does not set `LIBSQLITE3_SYS_USE_PKG_CONFIG`,
## so its build uses the bundled copy too. The crates' build scripts compile
## C (`ring`, the bundled SQLite), and rustc links through `cc`, so `gcc` is
## declared beside `rustc` and `cargo`. The crate's MSRV is 1.94.1.
##
## Options: `tlsNativeRoots` (default on, upstream's default for
## `ENABLE_TLS_NATIVE_ROOTS`) makes the sync client trust the system's
## certificate store instead of the bundled WebPKI roots. Spack (`task`)
## exposes no variant and Nixpkgs no override for it.

import std/os

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TaskwarriorVersion* = "3.6.0"
  TaskwarriorSourceRepository* =
    "https://github.com/GothenburgBitFactory/taskwarrior"
  TaskwarriorSourceUrl* = TaskwarriorSourceRepository &
    "/releases/download/v" & TaskwarriorVersion & "/task-" &
    TaskwarriorVersion & ".tar.gz"
  TaskwarriorSourceHash* =
    "2873ca80feb03ac202816d69a57f06403bf1c2d7ca082ac9f3aa06ad9f1d7a8a"
  TaskwarriorBuildDir* = ".repro/build/taskwarrior"
  TaskwarriorCrateCount* = 338
    ## Lines in `cargo-vendor.manifest`: every crates.io package of
    ## upstream's `Cargo.lock` except the workspace member itself.
  TaskwarriorNativeBuildDeps* = [
    "cmake >=3.24",
    "ninja",
    "gcc >=11",
    "rustc >=1.94.1",
    "cargo >=1.94.1",
  ]
  TaskwarriorBuildDeps* = [
    "util-linux",
  ]
  TaskwarriorCmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
    "TASK_USE_CORROSION_SUBMODULE=ON",
    "FETCHCONTENT_FULLY_DISCONNECTED=ON",
  ]
  TaskwarriorTlsNativeRootsConfigKey* =
    "package.taskwarriorSource.tlsNativeRoots"
    ## The key of the `tlsNativeRoots` configurable the `config:` block
    ## declares.

func taskwarriorCmakeOptions*(tlsNativeRoots: bool = true): seq[string] =
  ## The CMake cache variables for a build with or without the system's TLS
  ## roots. Rendered here so the build and the tests cannot disagree.
  result = @TaskwarriorCmakeOptions
  result.add("ENABLE_TLS_NATIVE_ROOTS=" &
    (if tlsNativeRoots: "ON" else: "OFF"))

func taskwarriorCargoEnv*(cargoHome: string): seq[(string, string)] =
  ## The environment of the CMake edges: cargo reads `config.toml` from
  ## `CARGO_HOME`, which is where the vendor step writes the source
  ## replacement, and `CARGO_NET_OFFLINE` makes any lookup the vendored
  ## closure cannot answer fail instead of reaching the network.
  @[("CARGO_HOME", cargoHome), ("CARGO_NET_OFFLINE", "true")]

proc taskwarriorTlsNativeRootsRequested*(): bool =
  ## The `tlsNativeRoots` configurable, `true` unless overridden. Read
  ## through the key-only reader, so a misspelt key fails instead of
  ## answering with a default.
  readConfigurable[bool](TaskwarriorTlsNativeRootsConfigKey)

proc orderAfterCargoVendor*(pkgName, projectRoot: string;
                            configureId: string): BuildActionDef =
  ## Emit the verified vendor step for the pinned crate closure and make
  ## the CMake configure edge depend on it. `cmake_package` takes no
  ## predecessors from its caller, so the edge gets the vendor stamp as a
  ## declared input; the engine orders an edge after the producer of each
  ## of its inputs.
  let plan = readVendorManifest(projectRoot)
  var fetchId, fetchStamp = ""
  let spec = registeredFetchSpec(pkgName)
  let expectedStamp = projectRoot / ".repro" / "fetch" /
    (spec.hashHex & ".stamp")
  for action in registeredBuildActions():
    if expectedStamp in action.outputs:
      fetchId = action.id
      fetchStamp = expectedStamp
  result = emitCargoVendorAction(projectRoot, pkgName, plan, fetchId,
    fetchStamp)
  for action in registeredBuildActions():
    if action.id == configureId:
      setRegisteredActionInputs(configureId, action.inputs & result.outputs)

package taskwarriorSource:
  versions:
    "3.6.0":
      sourceRevision = "v" & TaskwarriorVersion
      sourceUrl = TaskwarriorSourceUrl
      sourceRepository = TaskwarriorSourceRepository

  fetch:
    url: TaskwarriorSourceUrl
    sha256: TaskwarriorSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.24"
    "ninja"
    "gcc >=11"
    "rustc >=1.94.1"
    "cargo >=1.94.1"

  buildDeps:
    "util-linux"

  config:
    ## Trust the system's certificate store for sync servers instead of
    ## the bundled WebPKI roots (`ENABLE_TLS_NATIVE_ROOTS`).
    tlsNativeRoots: bool = true

  executable task:
    discard

  build:
    setCurrentOwningPackageOverride("taskwarriorSource")
    try:
      let projectRoot = activeProviderProjectRoot()
      let env =
        if projectRoot.len > 0:
          taskwarriorCargoEnv(cargoConfigDir(projectRoot))
        else: @[]
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = TaskwarriorBuildDir,
        generator = "Ninja",
        cacheVars = taskwarriorCmakeOptions(
          taskwarriorTlsNativeRootsRequested()),
        extraEnv = env,
        # configure_file() writes cmake.h into CMAKE_SOURCE_DIR, and cargo
        # keeps its lock files under CARGO_HOME, which is the vendor
        # step's `.cargo` directory inside the extracted source.
        allowSourceWrites = true)
      if projectRoot.len > 0:
        discard orderAfterCargoVendor("taskwarriorSource", projectRoot,
          pkg.buildEdge.id)
      discard pkg.executable("task")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "util-linux"
