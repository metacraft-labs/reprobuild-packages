## Contract test for the git-filter-repo source recipe: what it pins, what
## it publishes and installs, and what it needs at run time. It does not
## build git-filter-repo.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "git-filter-repo source recipe":
  test "pins upstream's release tarball":
    let spec = registeredFetchSpec("gitFilterRepoSource")
    check spec.packageName == "gitFilterRepoSource"
    check spec.url ==
      "https://github.com/newren/git-filter-repo/releases/download/v2.47.0/git-filter-repo-2.47.0.tar.xz"
    check spec.hashAlg == dshaSha256
    # The same digest Spack records for 2.47.0.
    check spec.hashHex ==
      "4662cbe5918196a9f1b5b3e1211a32e61cff1812419c21df4f47c5439f09e902"
    check spec.extractStrip == 1
    check spec.url == GitFilterRepoUrl
    check spec.hashHex == GitFilterRepoSha256

  test "publishes the git-filter-repo command":
    let artifacts = registeredArtifacts("gitFilterRepoSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gitFilterRepoSource"
    check artifacts[0].artifactName == "git-filter-repo"
    check artifacts[0].kind == dakExecutable

  test "needs Python and git when it runs, and no compiler to build":
    let runtime = registeredRuntimeDeps("gitFilterRepoSource")
    check "python3 >=3.6" in runtime
    check "git >=2.22" in runtime
    for dep in registeredNativeBuildDeps("gitFilterRepoSource"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("python3")

  test "installs the script and the shipped manual page, nothing else":
    check "repro_install:\\n" in GitFilterRepoInstallRule
    check "cp git-filter-repo " in GitFilterRepoInstallRule
    check "Documentation/man1/git-filter-repo.1" in GitFilterRepoInstallRule
    # Upstream's `install` fetches the page from a git branch; the rule
    # must not depend on it.
    check "repro_install: install" notin GitFilterRepoInstallRule
    check "snag_docs" notin GitFilterRepoInstallRule
