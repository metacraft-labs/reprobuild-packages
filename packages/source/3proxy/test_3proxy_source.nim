## Interface and graph-shape tests for the 3proxy source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/3proxy/repro" as threeProxyInterface

proc encodedText(action: BuildActionDef): string =
  ## Every argument value of one action, as a single searchable string.
  for arg in action.call.arguments:
    result.add(arg.encodedValue)
    result.add('\x1f')

proc actionsOfTool(tool: string): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == tool:
      result.add(action)

suite "threeProxySource source recipe":
  test "pins upstream's 1.0.5 source release asset":
    let spec = registeredFetchSpec("threeProxySource")
    check spec.url == ThreeProxySourceUrl
    check spec.url == "https://github.com/3proxy/3proxy/releases/download/" &
      "1.0.5/3proxy-1.0.5.tar.gz"
    check spec.hashHex == ThreeProxySourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("threeProxySource")
    check versions.len == 1
    check versions[0].version == ThreeProxyVersion
    check versions[0].sourceRevision == ThreeProxyVersion
    check versions[0].sourceUrl == ThreeProxySourceUrl
    check versions[0].sourceRepository == ThreeProxySourceRepository

  test "declares the CMake toolchain and the TLS and regex libraries":
    check registeredAuthoredNativeBuildDeps("threeProxySource") ==
      @ThreeProxyNativeBuildDeps
    check registeredBuildDeps("threeProxySource") == @ThreeProxyLibraryDeps
    check registeredRuntimeDeps("threeProxySource") == @ThreeProxyLibraryDeps

  test "configures with CMake and pins the features upstream detects":
    resetBuildActionRegistry()
    buildThreeProxySourcePackage()
    # Plain make and autotools play no part: the CMake project builds it.
    check actionsOfTool("make").len == 0
    let cmakeActions = actionsOfTool("cmake")
    check cmakeActions.len > 0
    var configured = false
    for action in cmakeActions:
      let text = action.encodedText()
      if ThreeProxyCmakeOptions.allIt(it in text):
        configured = true
    check configured
    for feature in ["3PROXY_USE_WOLFSSL=OFF", "3PROXY_USE_PAM=OFF",
                    "3PROXY_USE_ODBC=OFF", "3PROXY_USE_OPENSSL=ON",
                    "3PROXY_USE_PCRE2=ON"]:
      check feature in ThreeProxyCmakeOptions

  test "publishes the commands the interface declares":
    discard threeProxyInterface.pkg_3proxy
    let artifacts = registeredArtifacts("threeProxySource")
    check artifacts.mapIt(it.artifactName) == @ThreeProxyExecutables
    check artifacts.allIt(it.kind == dakExecutable)

    let declared = registeredArtifacts("3proxy")
    check declared.mapIt(it.artifactName) == @ThreeProxyExecutables
    check declared.allIt(it.kind == dakExecutable)
