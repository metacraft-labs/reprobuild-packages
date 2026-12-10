## The `etcd` from-source recipe.
##
## Three commands from one closure, each a module of its own reached by
## import path from the root module. The archive, the three packages and
## the version stamp are read back below.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "etcd source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("etcdSource")
    check spec.url ==
      "https://github.com/etcd-io/etcd/archive/refs/tags/v3.6.17.tar.gz"
    check spec.hashHex ==
      "9856e1643abcdcaa44f4747fcb0e7435c8d298559059675b9f8caf8e29764e51"
    check spec.extractStrip == 1

  test "publishes the server, the client and the offline utility":
    let artifacts = registeredArtifacts("etcdSource")
    var names: seq[string] = @[]
    for artifact in artifacts:
      check artifact.packageName == "etcdSource"
      check artifact.kind == dakExecutable
      names.add(artifact.artifactName)
    check names.len == 3
    check "etcd" in names
    check "etcdctl" in names
    check "etcdutl" in names

  test "builds each command by its module import path":
    # Directory paths would leave the root module (each holds a go.mod);
    # import paths resolve through the root module's replace directives.
    check EtcdServerPackage == "go.etcd.io/etcd/server/v3"
    check EtcdctlPackage == "go.etcd.io/etcd/etcdctl/v3"
    check EtcdutlPackage == "go.etcd.io/etcd/etcdutl/v3"

  test "declares a Go 1.26 toolchain and no other driver":
    var sawGo = false
    for dep in registeredNativeBuildDeps("etcdSource"):
      if dep.startsWith("go"):
        sawGo = true
        check dep.contains("1.26")
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
    check sawGo

  test "stamps the release commit":
    check EtcdLdflags == "-X go.etcd.io/etcd/api/v3/version.GitSHA=0689586"
