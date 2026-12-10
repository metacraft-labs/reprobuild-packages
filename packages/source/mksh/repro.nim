## mksh from source: the MirBSD Korn shell, a small POSIX shell with ksh
## extensions; the system shell of Android.
##
## Realizes the `mksh` interface (`packages/interfaces/mksh`).
##
## ## Source and digest
##
## R59c, the latest release. The primary site (mirbsd.org) did not answer on
## 2026-12-10, so the tarball was downloaded from its MirOS mirror on
## mbsd.evolvis.org, the URL in `fetch:`. Upstream publishes no checksum
## file beside it; the SHA-256 below was computed over that download, and
## equals the digest Nixpkgs pins for `mksh-R59c.tgz`.
##
## ## Build
##
## mksh has no configure script and no Makefile: upstream's `Build.sh`
## probes the compiler and builds the shell in one step. `-r` skips the
## nroff-formatted manual and the HTML FAQ, which need tools the shell does
## not. That is the whole of Nixpkgs' build (`pkgs/by-name/mk/mksh`:
## `sh ./Build.sh -r`, no CPPFLAGS, no patches), and of the install: the
## shell, its man page, and the sample `dot.mkshrc` as `share/mksh/mkshrc`.
## Spack has no mksh package. There are no build options to mirror.
##
## The constructor drives `make`, so the recipe writes a two-target
## Makefile into the source tree that runs exactly those steps.
##
## Built in the cloud sandbox (V2): `repro build packages/source/mksh
## --tool-provisioning=path` on Linux x86_64 with GCC 15.2, and the result
## ran `echo $KSH_VERSION` (`@(#)MIRBSD KSH R59 2020/10/31`).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MkshVersion* = "R59c"
  MkshSourceUrl* =
    "https://mbsd.evolvis.org/MirOS/dist/mir/mksh/mksh-" & MkshVersion & ".tgz"
  MkshSourceSha256* =
    "77ae1665a337f1c48c61d6b961db3e52119b38e58884d1c89684af31f87bc506"
  MkshBuildCommand* = "sh ./Build.sh -r"
  MkshMakefile* =
    "all:\n" &
    "\t" & MkshBuildCommand & "\n" &
    "install:\n" &
    "\tmkdir -p $(DESTDIR)/usr/bin $(DESTDIR)/usr/share/man/man1" &
      " $(DESTDIR)/usr/share/mksh\n" &
    "\tcp -f mksh $(DESTDIR)/usr/bin/mksh\n" &
    "\tcp -f mksh.1 $(DESTDIR)/usr/share/man/man1/mksh.1\n" &
    "\tcp -f dot.mkshrc $(DESTDIR)/usr/share/mksh/mkshrc\n"
    ## The Makefile the build writes beside `Build.sh`.

func mkshSourcePatches*(): seq[string] =
  ## Writes `MkshMakefile` into the extracted tree; `printf '%s'` keeps the
  ## text verbatim (its tabs and `$(DESTDIR)`), and `>` makes a rerun
  ## replace the file rather than append to it.
  @["printf '%s' '" & MkshMakefile & "' > ./src/Makefile"]

package mkshSource:
  versions:
    "R59c":
      sourceRevision = "mksh-" & MkshVersion
      sourceUrl = MkshSourceUrl
      sourceRepository = "https://github.com/MirBSD/mksh.git"

  fetch:
    url: "https://mbsd.evolvis.org/MirOS/dist/mir/mksh/mksh-R59c.tgz"
    sha256: "77ae1665a337f1c48c61d6b961db3e52119b38e58884d1c89684af31f87bc506"
    # The tarball wraps its tree in one `mksh/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # What `Build.sh` runs besides the compiler.
    "sh"
    "sed"
    "grep"
    "tr"
    "cat"
    "uname"
    "sort"
    "head"
    "rm"
    "chmod"
    # What the install target runs.
    "mkdir"
    "cp"

  config:
    discard

  executable mksh:
    discard

  build:
    setCurrentOwningPackageOverride("mkshSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
        skipConfigure = true,
        srcPatches = mkshSourcePatches())
      discard pkg.executable("mksh")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
