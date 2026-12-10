## Contract test for the from-source ``m4Source`` recipe: the pinned
## archive, the configure flags and their configurable, the build tools and
## the exported executable.

import std/[unittest]

import repro_project_dsl

import ./repro

suite "m4Source — from-source recipe contract":

  test "fetch spec pins the upstream tarball":
    let spec = registeredFetchSpec("m4Source")
    check spec.packageName == "m4Source"
    check spec.url == M4Url
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    check spec.hashAlg == dshaSha256
    check spec.hashHex == M4Sha256

  test "versions block records the release":
    let vs = registeredVersions("m4Source")
    check vs.len == 1
    check vs[0].version == M4Version
    check vs[0].sourceRevision == "v" & M4Version
    check vs[0].sourceUrl == M4Url
    check vs[0].sourceRepository == "https://git.savannah.gnu.org/git/m4.git"

  test "configure flags keep the upstream shell and refuse host libsigsegv":
    check M4SyscmdShellConfigKey in registeredConfigKeys()
    check m4SyscmdShell() == "/bin/sh"
    check m4ConfigureOptions(m4SyscmdShell()) == @[
      "--with-syscmd-shell=/bin/sh",
      "--without-libsigsegv",
    ]

  test "overriding syscmdShell changes only the shell flag":
    setConfigurable[string](M4SyscmdShellConfigKey, "/usr/bin/bash")
    try:
      check m4ConfigureOptions(m4SyscmdShell()) == @[
        "--with-syscmd-shell=/usr/bin/bash",
        "--without-libsigsegv",
      ]
    finally:
      resetConfigurable(M4SyscmdShellConfigKey)
    check m4SyscmdShell() == "/bin/sh"

  test "declares the build tools":
    let deps = registeredNativeBuildDeps("m4Source")
    check "make" in deps
    check "gcc >=11" in deps

  test "exports the m4 executable":
    let arts = registeredArtifacts("m4Source")
    check arts.len == 1
    check arts[0].packageName == "m4Source"
    check arts[0].artifactName == "m4"
    check arts[0].kind == dakExecutable
