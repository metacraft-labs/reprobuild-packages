## The `mosquitto` from-source recipe.
##
## The pinned tarball, the published commands and libraries, the options'
## defaults and the CMake entries they select are read back below. The
## cJSON default is the load-bearing one: turning it on without a cJSON
## package would make the configure step fail.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "mosquitto source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("mosquittoSource")
    check spec.url ==
      "https://mosquitto.org/files/source/mosquitto-2.0.23.tar.gz"
    check spec.hashHex ==
      "dc815cbd9f27db2fa7fcb06390f7ec1d65b5300827f4c1c7402e62ce9cfd5660"
    check spec.extractStrip == 1

  test "publishes the broker, the clients and both libraries":
    var executables, libraries: seq[string]
    for artifact in registeredArtifacts("mosquittoSource"):
      check artifact.packageName == "mosquittoSource"
      case artifact.kind
      of dakExecutable: executables.add(artifact.artifactName)
      of dakLibrary: libraries.add(artifact.artifactName)
      else: discard
    for name in ["mosquitto", "mosquitto_pub", "mosquitto_sub",
                 "mosquitto_rr", "mosquitto_passwd"]:
      check name in executables
    check "libmosquitto" in libraries
    check "libmosquittopp" in libraries

  test "options default to TLS on and every library the catalog lacks off":
    check MosquittoWithTls
    check not MosquittoWithCjson
    check not MosquittoWithWebsockets
    check not MosquittoWithSrv
    check not MosquittoWithSystemd
    check not MosquittoWithStaticLibraries

  test "the options select the matching CMake entries":
    let vars = mosquittoCacheVars()
    check "WITH_TLS=ON" in vars
    check "WITH_TLS_PSK=ON" in vars
    check "WITH_CJSON=OFF" in vars
    check "WITH_WEBSOCKETS=OFF" in vars
    check "WITH_SRV=OFF" in vars
    check "WITH_SYSTEMD=OFF" in vars
    check "WITH_STATIC_LIBRARIES=OFF" in vars
    # Man pages need xsltproc and DocBook; upstream fails without them.
    check "DOCUMENTATION=OFF" in vars
    check "CMAKE_INSTALL_LIBDIR=lib" in vars

  test "declares CMake and OpenSSL against catalog identities":
    var sawCmake = false
    for dep in registeredNativeBuildDeps("mosquittoSource"):
      if dep.startsWith("cmake"):
        sawCmake = true
      check not dep.startsWith("go")
    check sawCmake
    var sawOpenssl = false
    for dep in registeredBuildDeps("mosquittoSource"):
      if dep.startsWith("openssl"):
        sawOpenssl = true
      # Not packaged in the catalog yet; see the recipe header.
      check not dep.startsWith("cjson")
      check not dep.startsWith("libwebsockets")
    check sawOpenssl
