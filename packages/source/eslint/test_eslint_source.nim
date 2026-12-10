## Contract tests for the ESLint source recipe: the pinned release, the
## committed build closure and the build it emits.

import std/[strutils, unittest]

import repro_project_dsl

import ../npm_tree_package
import ../npm_tree_test_support
import ./repro

let lock = readLock(recipeFile(currentSourcePath(),
  "npm-build-closure.package-lock.json"))
let manifest = parseClosureManifest(recipeFile(currentSourcePath(),
  "npm-build-closure.manifest"))

suite "eslintSource source recipe":
  test "pins the release archive":
    let spec = registeredFetchSpec("eslintSource")
    check spec.url == "https://registry.npmjs.org/eslint/-/eslint-10.16.0.tgz"
    check spec.hashHex == EslintSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("eslintSource")
    check versions.len == 1
    check versions[0].version == EslintVersion
    check versions[0].sourceRevision == "v" & EslintVersion
    check versions[0].sourceUrl == EslintSourceUrl
    check versions[0].sourceRepository == EslintSourceRepository

  test "declares node and npm, and nothing to compile":
    check registeredAuthoredNativeBuildDeps("eslintSource") ==
      @EslintNativeBuildDeps
    check registeredBuildDeps("eslintSource") == newSeq[string]()
    check registeredRuntimeDeps("eslintSource") == @[EslintNodeRequirement]

  test "the committed lock is the release's":
    check lockRootIs(lock, "eslint", EslintVersion)

  test "the manifest pins exactly the lock's production closure":
    check manifestMatchesLock(manifest, lock).len == 0
    check manifest.len == 77

  test "the production closure is plain JavaScript from the registry":
    check productionMembersNeedingMoreThanFiles(lock).len == 0

  test "the lock links only the project itself and a development workspace":
    let links = linkEntries(lock)
    check links.len == 2
    for (key, resolved) in links:
      if key == "node_modules/eslint":
        check resolved.len == 0
      else:
        check linkTargetIsDevelopmentOnly(lock, resolved)

  test "the build installs the production closure offline and the tree":
    resetBuildActionRegistry()
    resetTargetExportRegistry()
    buildEslintSourcePackage()
    let build = treeBuildScript("eslintSource")
    check undeclaredBuildTools("eslintSource").len == 0
    check ("npm ci " & NpmTreeCiArgs.join(" ")) in build
    check "npm_config_offline=true" in build
    let install = treeInstallScript("eslintSource")
    check "/usr/lib/node_modules/eslint\"" in install
    check launcherLine("eslint", "bin/eslint.js") in install
    check "/usr/bin/eslint.cmd\"" in install
