## The `duckdb` from-source recipe: the pinned commit, the offline default,
## and the version stamp a `git archive` source needs.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "duckdb source recipe":
  test "pins the release commit as a git archive":
    let spec = registeredFetchSpec("duckdbSource")
    check spec.url == "https://github.com/duckdb/duckdb"
    check spec.gitRevision == DuckdbCommit
    check spec.gitRevision.len == 40
    check spec.hashHex == DuckdbArchiveSha256
    # `git archive` writes no top-level directory.
    check spec.extractStrip == 0

  test "publishes the shell":
    let artifacts = registeredArtifacts("duckdbSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "duckdb"
    check artifacts[0].kind == dakExecutable

  test "declares the CMake toolchain and git":
    let deps = registeredNativeBuildDeps("duckdbSource")
    for tool in ["cmake >=3.14", "ninja >=1.10", "gcc >=11", "git"]:
      check tool in deps
    # 2.0 vendors mbedtls; nothing in this build finds OpenSSL.
    for dep in deps:
      check not dep.startsWith("openssl")

  test "stamps the version and commit a git archive lacks":
    let vars = duckdbCacheVars()
    # Exactly `v<major>.<minor>.<patch>`: 2.0 rejects the
    # `v<version>-0-g<rev>` form and would leave the SOVERSION unset.
    check "OVERRIDE_GIT_DESCRIBE=v2.0.1" in vars
    check ("GIT_COMMIT_HASH=" & DuckdbCommit) in vars
    check "BUILD_UNITTESTS=OFF" in vars

  test "defaults to no network extension installs":
    check readConfigurable[bool](DuckdbExtensionLoadKey) == false
    check readConfigurable[bool](DuckdbAutocompleteKey) == true
    let vars = duckdbRequestedCacheVars()
    check "ENABLE_EXTENSION_LOAD=OFF" in vars
    check "DUCKDB_CAPABILITIES=none" in vars
    check "BUILD_EXTENSIONS=autocomplete" in vars

  test "the opt-in keeps the build directory out of the binary":
    let vars = duckdbCacheVars(extensionLoad = true)
    check "ENABLE_EXTENSION_LOAD=ON" in vars
    # Upstream's release capabilities; the default set would also bake the
    # build tree in as the local extension repository.
    check "DUCKDB_CAPABILITIES=httplib;loadable_extensions" in vars
    for v in vars:
      check "local_extension_repository" notin v

  test "realizes the release the archive interface pins":
    check DuckdbVersion == "2.0.1"
