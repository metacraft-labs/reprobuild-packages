## `clifm` from source: the command line file manager, a shell-like file
## manager driven from its prompt.
##
## ## What the version pins
##
## 1.29, the latest stable release, from the source tarball upstream
## attaches to the release (`clifm-1.29.tar.gz`, 1 712 528 bytes). Digest
## source: upstream's published checksum, `clifm-1.29.tar.gz.sha256` on
## the same release, which matched the downloaded bytes (2026-12-10). The
## tarball unpacks to the tree of the tag `v1.29`: commit
## `b49648ddb368c8927406231d374390b7a9bb4a30`, tree
## `ff50e014fb6ba9f31a9ec511d51634560d2429c3` (`diff -r` against a
## `git archive` of that commit found no difference).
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
  ClifmTarballUrl* = "https://github.com/leo-arch/clifm/releases/download/v" &
    ClifmVersion & "/clifm-" & ClifmVersion & ".tar.gz"
  ClifmTarballSha256* =
    "dfdc0f339437345d9d5d8c2cb4bd43294c05821ebc8d5f0c9abfa4eec8f6c905"
  ClifmCommit* = "b49648ddb368c8927406231d374390b7a9bb4a30"
    ## The commit the tag `v1.29` names; the tarball holds its tree.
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
      sourceUrl = ClifmTarballUrl
      sourceRepository = "https://github.com/leo-arch/clifm.git"

  fetch:
    url: ClifmTarballUrl
    sha256: ClifmTarballSha256
    extractStrip: 1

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
