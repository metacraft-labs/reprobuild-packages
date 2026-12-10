## `clifm` from source: the command line file manager, a shell-like file
## manager driven from its prompt.
##
## ## What the version pins
##
## 1.29, the latest stable release. The tag `v1.29` names commit
## `b49648ddb368c8927406231d374390b7a9bb4a30` (tree
## `ff50e014fb6ba9f31a9ec511d51634560d2429c3`). Upstream publishes no
## release tarball beyond GitHub's tag archive, so the source is a
## `git archive` of that commit: the archive endpoint is not reachable from
## every build host, the git protocol is, and a commit pins the tree where
## a tag name can be moved. Digest source: bytes downloaded and hashed
## here, since upstream publishes no checksum. `git archive --format=tar
## <commit> | sha256sum` gave the value below with git 2.43.0 and with git
## 2.53.0 (2026-12-10). The tar writer's bytes can change with git itself;
## after a git upgrade a mismatch is checked against the tree id first.
##
## Not built: the contract test beside this file checks the declaration;
## no build of this recipe has run.
##
## ## How it builds
##
## clifm has no configure script, only Makefiles, so this is the make-only
## shape of `packages/source/libcap` (`skipConfigure`, the settings as
## make command-line variables). The build uses `misc/GNU/Makefile`, the
## variant upstream documents for building without libmagic
## (`make -f misc/GNU/Makefile _NO_MAGIC=1`): with `_NO_MAGIC` it adds
## `-D_NO_MAGIC` and drops `-lmagic`, and clifm asks the `file` program for
## MIME types at run time instead. Its install rule is the same as the
## default Makefile's. Both Makefiles detect the OS with `uname -s`.
##
## * `PREFIX=/usr`: the binary, manual page, completions and the data
##   directory (`/usr/share/clifm`, compiled in as `CLIFM_DATADIR`) under
##   the staged `/usr`, as the catalog's autotools recipes install.
## * `LIBS_Linux`: upstream's Linux link line (`-lreadline -lacl -lcap`
##   without `-lmagic`) plus the two libraries the catalog's shared
##   readline and libacl themselves need, `-ltinfow` and `-lattr`. Naming
##   them lets the linker resolve those dependencies from the same search
##   path as the rest of the link.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/cl/clifm/package.nix`, at 1.29) builds the
## default Makefile with `PREFIX` and `DATADIR` set, against libcap, acl,
## file (libmagic), readline and python3, and runs a version check. The
## deviations: libmagic is off, as in the catalog's other file-handling
## recipes; python3 is not declared, because it serves only the helper
## scripts installed under `share/clifm/tools` (Nixpkgs needs it to rewrite
## their shebangs); and the link line names readline's and libacl's own
## dependencies, as above. It has no override arguments to mirror; clifm's
## many `_NO_*` build switches are left at upstream's defaults apart from
## `_NO_MAGIC`. Spack has no clifm package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ClifmVersion* = "1.29"
  ClifmCommit* = "b49648ddb368c8927406231d374390b7a9bb4a30"
  ClifmTreeId* = "ff50e014fb6ba9f31a9ec511d51634560d2429c3"
    ## `git rev-parse <commit>^{tree}`, independent of git's tar writer.
  ClifmGitUrl* = "https://github.com/leo-arch/clifm"
  ClifmArchiveSha256* =
    "5e29e9e9bba3f15b0779caab5299b34b3b8fefbd40f511cbc83c03e88c8dad62"
  ClifmMakefile* = "misc/GNU/Makefile"
  ClifmMakeSettings* = @[
    "PREFIX=/usr",
    "_NO_MAGIC=1",
    "LIBS_Linux=-lreadline -ltinfow -lacl -lattr -lcap",
  ]

package clifmSource:
  versions:
    "1.29":
      sourceRevision = ClifmCommit
      sourceUrl = ClifmGitUrl
      sourceRepository = ClifmGitUrl & ".git"

  fetch:
    gitUrl: ClifmGitUrl
    gitRevision: ClifmCommit
    sha256: ClifmArchiveSha256
    # `git archive` has no top-level directory: the Makefiles land at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # The Makefile's `OS != uname -s`.
    "uname"

  buildDeps:
    "readline >=8.0"
    "ncurses >=6.0"
    "libacl"
    "libattr"
    "libcap"

  config:
    discard

  executable clifm:
    discard

  build:
    setCurrentOwningPackageOverride("clifmSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        # With `skipConfigure`, these are make command-line variables for
        # both the build and the install.
        configureOptions = ClifmMakeSettings,
        # Passed to make as is, ahead of the variables: it selects the
        # Makefile rather than assigning one.
        makeVars = @["--file=" & ClifmMakefile])
      discard pkg.executable("clifm")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "readline >=8.0"
    "ncurses >=6.0"
    "libacl"
    "libattr"
    "libcap"
