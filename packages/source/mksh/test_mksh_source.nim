## The mksh from-source recipe: what it fetches, and the Makefile it writes
## around upstream's `Build.sh`.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "mksh source recipe":
  test "pins the R59c tarball":
    let spec = registeredFetchSpec("mkshSource")
    check spec.url ==
      "https://mbsd.evolvis.org/MirOS/dist/mir/mksh/mksh-R59c.tgz"
    check spec.url == MkshSourceUrl
    check spec.hashHex == MkshSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the upstream tag and repository":
    let vs = registeredVersions("mkshSource")
    check vs.len == 1
    check vs[0].version == MkshVersion
    check vs[0].sourceRevision == "mksh-R59c"
    check vs[0].sourceRepository == "https://github.com/MirBSD/mksh.git"

  test "publishes the mksh command":
    let arts = registeredArtifacts("mkshSource")
    check arts.len == 1
    check arts[0].packageName == "mkshSource"
    check arts[0].artifactName == "mksh"
    check arts[0].kind == dakExecutable

  test "needs no library, only the tools Build.sh runs":
    check registeredBuildDeps("mkshSource").len == 0
    let native = registeredNativeBuildDeps("mkshSource")
    for tool in ["make", "sh", "sed", "grep", "tr", "cat", "uname"]:
      check tool in native
    # A configure-driven build would need these; Build.sh does not.
    check "autoconf" notin native
    check "automake" notin native

  test "the Makefile runs Build.sh -r, as Nixpkgs does":
    check MkshBuildCommand == "sh ./Build.sh -r"
    check MkshMakefile.startsWith("all:\n\tsh ./Build.sh -r\n")

  test "the install target places the shell, its manual and the sample rc":
    check "\tcp -f mksh $(DESTDIR)/usr/bin/mksh\n" in MkshMakefile
    check "\tcp -f mksh.1 $(DESTDIR)/usr/share/man/man1/mksh.1\n" in
      MkshMakefile
    check "\tcp -f dot.mkshrc $(DESTDIR)/usr/share/mksh/mkshrc\n" in
      MkshMakefile

  test "the Makefile is written verbatim and replaced on a rerun":
    let patches = mkshSourcePatches()
    check patches.len == 1
    check patches[0].startsWith("printf '%s' '")
    check patches[0].endsWith("' > ./src/Makefile")
    # A single quote inside the text would end the shell word early.
    check '\'' notin MkshMakefile
