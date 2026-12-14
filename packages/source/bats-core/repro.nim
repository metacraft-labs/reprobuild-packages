## `bats-core` from its upstream tagged source.
##
## Bats, the Bash Automated Testing System: `bats` runs `.bats` files, Bash
## scripts whose `@test` blocks are TAP test cases. It is shell source only;
## upstream's `install.sh <prefix> [base_libdir]` lays it out as `bin/bats`,
## `libexec/bats-core/*`, `<base_libdir>/bats-core/*.bash` and the two
## prebuilt man pages, and rewrites `BATS_BASE_LIBDIR` in `bin/bats` to the
## chosen base libdir. `bin/bats` finds the rest of the tree from its own
## resolved path, so the install is relocatable.
##
## ## How it is installed
##
## `bash ./install.sh $out/usr lib`, as Spack's `bats` package runs it
## (`bash("./install.sh", prefix)`) and Nixpkgs does (`./install.sh $out`):
## the install tree is `$out/usr`, and `lib` is upstream's default base
## libdir, spelled out. Nixpkgs then rewrites every command lookup to an
## absolute store path with resholve; this recipe keeps upstream's `PATH`
## lookups, as Spack and the distributions do, and declares what the scripts
## always run as runtime dependencies: Bash 3.2 or later (checked by `bats`
## itself), coreutils, find and grep. The tools only some features run are
## found on `PATH` when used, as upstream documents: GNU parallel for
## `--jobs`, `flock` or `shlock` for its semaphores, `tput` for the terminal
## width, `hostname` for the JUnit formatter and `ps`/`pkill` for timeouts.
##
## Nixpkgs' only override argument, `doInstallCheck` (default on), gates the
## upstream test suite in `passthru.tests`, not the build, and Spack declares
## no variants, so this recipe declares no options. The helper libraries are
## the `bats-support` and `bats-assert` packages; they install into
## `usr/lib/bats`, the default `BATS_LIB_PATH` of this `bats`.
##
## ## What the version and digest pin
##
## 1.14.0, the latest release (tag `v1.14.0`, commit
## `eb7f42f8d608ac693d7a4b67474f6714ea68cfc5`, 2026-07-21). Upstream publishes
## tags but no release archives and no checksums, so the fetch is the
## git-archive form: a shallow clone of the tag and `git archive --format=tar
## HEAD`. The SHA-256 below was computed over that archive, made from a clone
## downloaded for this recipe; git 2.53.0 and git 2.43.0 write the same bytes,
## and the tag's `.gitattributes` sets only line endings (`*.sh` and
## `libexec/*` as LF), no `export-subst` or `export-ignore`.
##
## Built in the cloud sandbox (V2) with `repro build --tool-provisioning=path`,
## from a fetch cache seeded with the archive above: this engine's
## custom-shell fetch downloads a `gitUrl:` source with curl rather than
## cloning it. The installed `bats --version` reported
## 1.14.0, and it ran a `.bats` file using bats-support and bats-assert.

import repro_project_dsl

const
  BatsCoreVersion* = "1.14.0"
  BatsCoreTag* = "v" & BatsCoreVersion
  BatsCoreRepository* = "https://github.com/bats-core/bats-core"
  BatsCoreGitUrl* = BatsCoreRepository & ".git"
  BatsCoreCommit* = "eb7f42f8d608ac693d7a4b67474f6714ea68cfc5"
    ## The commit the tag names. Recorded for review; the fetch pins the tag,
    ## and the digest below pins what the tag must still resolve to.
  BatsCoreArchiveSha256* =
    "4d6d22b88ec983ed39813b52e8d208a234c4277ccc1793f2141abb9027bdb87b"
  BatsCoreBaseLibdir* = "lib"
    ## `install.sh`'s second argument, upstream's default.
  BatsCoreNativeBuildDeps* = [
    "bash",
    "coreutils",
  ]
  BatsCoreRuntimeDeps* = [
    "bash >=3.2",
    "coreutils",
    "find",
    "grep",
  ]

package batsCoreSource:
  versions:
    "1.14.0":
      sourceRevision = BatsCoreTag
      sourceUrl = BatsCoreGitUrl
      sourceRepository = BatsCoreRepository

  fetch:
    gitUrl: BatsCoreGitUrl
    gitRevision: BatsCoreTag
    sha256: BatsCoreArchiveSha256
    # `git archive` writes no top-level directory, so nothing is stripped.
    extractStrip: 0

  nativeBuildDeps:
    ## `install.sh` is a Bash script.
    "bash"
    ## `install.sh` runs `install`; the staging step runs mkdir and ln.
    "coreutils"

  config:
    discard

  executable bats:
    build:
      shell "bash ./install.sh \"$out/usr\" " & BatsCoreBaseLibdir
      # The custom-shell convention stages `$out/bin/<member>` by copying the
      # file this link names, which is the launcher alone. The install
      # mirror carries the whole `$out/usr` tree, where `usr/bin/bats` finds
      # `usr/libexec/bats-core` from its own resolved path.
      shell "mkdir -p \"$out/bin\" && ln -sf ../usr/bin/bats \"$out/bin/bats\""

  runtimeDeps:
    "bash >=3.2"
    "coreutils"
    "find"
    "grep"
