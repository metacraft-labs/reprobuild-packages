## `duckdb` from source: the DuckDB command-line shell.
##
## ## What the version pins
##
## Upstream release 2.0.1, tag `v2.0.1`, commit
## `8d78114e90a53823803660bf821f6073ac87da8c` (a lightweight tag), the same
## release `packages/interfaces/duckdb` realizes from upstream's Linux x86_64
## archive.
##
## The source is GitHub's archive of the tag. Upstream publishes no checksum
## for it, and github.com archive downloads were refused from the sandbox
## this recipe was written in (HTTP 403), so the SHA-256 below is over bytes
## reproduced there the way GitHub writes the archive:
## `git archive --format=tar --prefix=duckdb-2.0.1/ <commit> | gzip -n`
## (git 2.43.0, GNU gzip, 2026-12-10). The same command reproduced this
## catalog's pinned shfmt 3.12.0 archive digest and Spack's digest of
## duckdb's own 1.5.2 archive byte for byte. A mismatch is checked against
## `DuckdbTreeId` first.
##
## ## What is built
##
## The shell (`bin/duckdb`) with the extensions DuckDB 2.0's own
## `extension/extension_config.cmake` links statically -- core_functions,
## parquet, json and icu (ICU is the bundled copy, no system ICU) -- plus
## autocomplete, which the shell's TAB completion calls. Unit tests are off.
##
## Extension loading is compiled out by default: `ENABLE_EXTENSION_LOAD=OFF`
## and `DUCKDB_CAPABILITIES=none`. Upstream's build, nixpkgs' and Spack's
## install missing extensions from extensions.duckdb.org on first use
## (`autoinstall_known_extensions` and `autoload_known_extensions` default to
## true); this build cannot reach the network at query time, and an
## `INSTALL`/`LOAD` of an extension that is not linked in fails with
## "Loading external extensions is not supported". `extensionLoad = true`
## turns loading back on with upstream's release capabilities (httplib and
## loadable extensions, but not `local_extension_repository`, which would bake
## the build directory into the binary as the install source).
##
## DuckDB reads its version from `git describe` and its commit from
## `git log`; a release archive has neither, so both are passed:
## `OVERRIDE_GIT_DESCRIBE` must be exactly `v<major>.<minor>.<patch>` (the
## `v2.0.1-0-g<rev>` form nixpkgs passes for 1.5 no longer matches 2.0's
## pattern) and `GIT_COMMIT_HASH` the full commit. `duckdb --version` then
## prints `v2.0.1 (Cyanoptera) 8d78114e90`, as upstream's binary does.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/du/duckdb/package.nix` (1.5.5): cmake + ninja +
## python3, `openssl` as a build input, `DUCKDB_EXTENSION_CONFIGS` pointed at
## `.github/config/in_tree_extensions.cmake` (which adds tpch, tpcds and
## demo_capi), `BUILD_UNITTESTS` tied to its install check, and a patch to
## the unit-test progress reporter that 2.0.1 already carries. This recipe
## takes cmake + ninja, `OVERRIDE_GIT_DESCRIBE` and unit tests off; it
## leaves out openssl (2.0 vendors mbedtls and has no `find_package(OpenSSL)`),
## python3 (only used to stage the local extension repository this build does
## not make) and the extra in-tree extensions.
##
## Spack `duckdb/package.py` (1.5.2): variants `autocomplete` (default on),
## `json` and `parquet` (on), `icu` (bundled, off in favour of `icu4c`),
## `tpch`/`tpce` (off), `extension_autoload`/`extension_autoinstall` (off,
## though its `cmake_args` passes both as 1). Mirrored here as the
## `autocomplete` configurable (default on) and `extensionLoad` (default
## off). json, parquet and icu are always linked by 2.0's base extension
## config; `ENABLE_EXTENSION_AUTOLOADING`/`_AUTOINSTALL`, which Spack passes,
## were removed in 2.0 and only warn.
##
## Build status: see `DuckdbBuildStatus`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DuckdbVersion* = "2.0.1"
  DuckdbCommit* = "8d78114e90a53823803660bf821f6073ac87da8c"
  DuckdbArchiveUrl* =
    "https://github.com/duckdb/duckdb/archive/refs/tags/v2.0.1.tar.gz"
  DuckdbArchiveSha256* =
    "1deae9d4917bd069c46c25c6ddbe51a2ef06cc7c12e6a10132af4fa0fb834a14"
    ## 119 467 578 bytes; see the header for how it was taken.
  DuckdbTreeId* = "1d0f4a422bcf67ebec3f7e9a91bfdc11eb9062b3"
    ## `git rev-parse <commit>^{tree}`, whatever git wrote the archive.
  DuckdbBuildStatus* = "built in the cloud sandbox (V2)"
    ## 2026-12-10, repro 0.2.38 (reprobuild 053c9e1), path-mode tools
    ## (cmake 4.1.2, ninja 1.13.2, gcc 15.2.0), unlimited `--parallel`:
    ## 1345 s for the whole `repro build` on 4 vCPU (with this build
    ## directory; 1530 s before it), host memory in use peaking at 8.2 GB
    ## of 16 GB. The shell printed
    ## `v2.0.1 (Cyanoptera) 8d78114e90`, ran `select 42`, summed a CSV
    ## through `read_csv`, wrote and read Parquet, extracted JSON, and
    ## refused `install httpfs` ("Installing external extensions is not
    ## supported").
  DuckdbBuildDir* = ".repro/build/cmake/duckdb"
    ## Two levels below the scratch tree, on purpose. DuckDB's top-level
    ## CMakeLists copies `compile_commands.json` to
    ## `<build dir>/../../.cache/clangd` on every build (unconditionally:
    ## `CMAKE_EXPORT_COMPILE_COMMANDS` is a plain `set`, not an option). With
    ## the default `build/` that is `packages/source/.cache`, outside the
    ## recipe, where the catalog check reads it as a recipe without a
    ## `repro.nim`; here it lands in the ignored `.repro/build/.cache`.
  DuckdbAutocompleteKey* = "package.duckdbSource.autocomplete"
  DuckdbExtensionLoadKey* = "package.duckdbSource.extensionLoad"

func duckdbCacheVars*(autocomplete: bool = true; extensionLoad: bool = false):
    seq[string] =
  ## The CMake cache variables of the build. Pure, so the recipe test reads
  ## the same list the build passes.
  result = @[
    "CMAKE_BUILD_TYPE=Release",
    "BUILD_UNITTESTS=OFF",
    "BUILD_SHELL=ON",
    "OVERRIDE_GIT_DESCRIBE=v" & DuckdbVersion,
    "GIT_COMMIT_HASH=" & DuckdbCommit,
  ]
  if autocomplete:
    result.add("BUILD_EXTENSIONS=autocomplete")
    result.add("LINK_CORE_EXTENSIONS=ON")
  if extensionLoad:
    result.add("ENABLE_EXTENSION_LOAD=ON")
    result.add("DUCKDB_CAPABILITIES=httplib;loadable_extensions")
  else:
    result.add("ENABLE_EXTENSION_LOAD=OFF")
    result.add("DUCKDB_CAPABILITIES=none")

proc duckdbRequestedCacheVars*(): seq[string] =
  duckdbCacheVars(
    autocomplete = readConfigurable[bool](DuckdbAutocompleteKey),
    extensionLoad = readConfigurable[bool](DuckdbExtensionLoadKey))

package duckdbSource:
  versions:
    "2.0.1":
      sourceRevision = "v" & DuckdbVersion
      sourceUrl = DuckdbArchiveUrl
      sourceRepository = "https://github.com/duckdb/duckdb.git"

  fetch:
    url: "https://github.com/duckdb/duckdb/archive/refs/tags/v2.0.1.tar.gz"
    sha256: "1deae9d4917bd069c46c25c6ddbe51a2ef06cc7c12e6a10132af4fa0fb834a14"
    # A GitHub tag archive wraps its tree in one `duckdb-2.0.1/` directory.
    extractStrip: 1

  nativeBuildDeps:
    # `cmake_minimum_required(VERSION 3.14...3.29)`.
    "cmake >=3.14"
    "ninja >=1.10"
    # C++17 (DuckDB's default standard) and C for the vendored libraries.
    "gcc >=11"

  config:
    ## Link the autocomplete extension, which the shell's TAB completion
    ## calls (Spack's `autocomplete` variant, default on).
    autocomplete: bool = true
    ## Build with external extension loading (httplib + loadable extensions,
    ## upstream's release capabilities). Off: nothing is installed from the
    ## network at query time.
    extensionLoad: bool = false

  executable duckdb:
    discard

  build:
    setCurrentOwningPackageOverride("duckdbSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = DuckdbBuildDir,
        generator = "Ninja",
        cacheVars = duckdbRequestedCacheVars())
      discard pkg.executable("duckdb")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
