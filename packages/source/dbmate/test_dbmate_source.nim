## The `dbmate` from-source recipe: the pinned commit, and a cgo build with
## upstream's SQLite tags (without cgo, SQLite support silently drops out).

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "dbmate source recipe":
  test "pins the release commit as a git archive":
    let spec = registeredFetchSpec("dbmateSource")
    check spec.url == "https://github.com/amacneil/dbmate"
    check spec.gitRevision == DbmateCommit
    check spec.gitRevision.len == 40
    check spec.hashHex == DbmateArchiveSha256
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("dbmateSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "dbmate"
    check artifacts[0].kind == dakExecutable

  test "declares go, the C compiler cgo needs, and git":
    let deps = registeredNativeBuildDeps("dbmateSource")
    check "go >=1.26" in deps
    check "gcc >=11" in deps
    check "git" in deps
    for dep in deps:
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")

  test "builds with upstream's SQLite tags":
    for tag in ["sqlite_omit_load_extension", "sqlite_fts5"]:
      check tag in DbmateTags
    # The version is a source constant; no ldflags variable stamps it.
    check "-X" notin DbmateLdflags
