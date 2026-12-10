## The `abduco` recipe: the 0.6 release tarball, built by upstream's plain
## Makefile.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "abduco source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("abducoSource")
    check spec.url ==
      "https://www.brain-dump.org/projects/abduco/abduco-0.6.tar.gz"
    check spec.hashHex ==
      "c90909e13fa95770b5afc3b59f311b3d3d2fdfae23f9569fa4f96a3e192a35f4"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The tarball wraps its tree in `abduco-0.6/`.
    check spec.extractStrip == 1
    let versions = registeredVersions("abducoSource")
    check versions.len == 1
    check versions[0].version == AbducoVersion
    check spec.url.endsWith("/abduco-" & AbducoVersion & ".tar.gz")

  test "publishes the abduco command":
    let artifacts = registeredArtifacts("abducoSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "abduco"
    check artifacts[0].kind == dakExecutable

  test "passes make only what config.mk does not append to":
    check @AbducoMakeVars == @["PREFIX=/usr", "CC=gcc"]
    # `config.mk` adds -std=c99, the feature-test macros, -DVERSION and
    # -lutil with `+=`; a command-line CFLAGS or LDFLAGS would drop them.
    for value in AbducoMakeVars:
      check not value.startsWith("CFLAGS=")
      check not value.startsWith("CPPFLAGS=")
      check not value.startsWith("LDFLAGS=")
      check not value.startsWith("LIBS=")

  test "declares the compiler, make and what upstream's install runs":
    let nativeDeps = registeredNativeBuildDeps("abducoSource")
    for tool in ["make", "gcc >=11", "strip", "sed", "mkdir", "cp", "chmod",
                 "rm"]:
      check tool in nativeDeps
    # forkpty comes from the C library; nothing else is linked.
    check registeredBuildDeps("abducoSource").len == 0
    check registeredRuntimeDeps("abducoSource").len == 0
