## The `usql` from-source recipe: the pinned commit, upstream's release tags
## and version stamp, and the DuckDB driver left out by default.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "usql source recipe":
  test "pins the release commit as a git archive":
    let spec = registeredFetchSpec("usqlSource")
    check spec.url == "https://github.com/xo/usql"
    check spec.gitRevision == UsqlCommit
    check spec.gitRevision.len == 40
    check spec.hashHex == UsqlArchiveSha256
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("usqlSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "usql"
    check artifacts[0].kind == dakExecutable

  test "declares go, the C compiler cgo needs, and git":
    let deps = registeredNativeBuildDeps("usqlSource")
    check "go >=1.26.1" in deps
    check "gcc >=11" in deps
    check "git" in deps
    for dep in deps:
      # The from-source-go convention declines a competing driver.
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")

  test "stamps the release version the way upstream's build does":
    check "-X github.com/xo/usql/text.CommandVersion=0.21.6" in UsqlLdflags
    check "-X github.com/xo/usql/text.CommandName=usql" in UsqlLdflags

  test "keeps upstream's tags and drops the prebuilt DuckDB driver":
    check readConfigurable[bool](UsqlDuckdbDriverKey) == false
    let tags = usqlRequestedTags()
    for tag in UsqlReleaseTags:
      check tag in tags
    check "most" in tags
    check "no_adodb" in tags
    check "no_duckdb" in tags
    check "no_duckdb" notin usqlTags(duckdbDriver = true)
