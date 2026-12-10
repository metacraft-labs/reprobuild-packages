## darkhttpd built from its upstream release tag.
##
## darkhttpd is a single-threaded static web server in one C file:
## `darkhttpd <dir> --port N` serves a directory, with directory listings,
## byte ranges, keep-alive, chroot and privilege dropping. The recipe
## realizes the `darkhttpd` interface.
##
## ## Source and digest
##
## 1.17, upstream's newest tag (`v1.17`, the "darkhttpd 1.17 release"
## commit). Upstream publishes no release tarball and no checksum, only the
## tag, and GitHub's generated tag archive did not download from the
## sandbox this recipe was written in. So the fetch is the DSL's git form:
## the commit the tag names, fetched by its id, then
## `git archive --format=tar HEAD`. The SHA-256 is computed over that
## archive, made from bytes this recipe's author fetched by plain git
## (git 2.43); the tree it holds has the same NAR hash nixpkgs pins for
## v1.17 (`sha256-d5pDUY1EbVjykb4in4hhbgbjIXJtj133nRAQ84ASicQ=`). A
## `git archive` has no top-level directory, so nothing is stripped.
##
## Build status: not built.
##
## ## Build
##
## Upstream's Makefile has a single rule, `$(CC) $(CFLAGS) $(LDFLAGS)
## darkhttpd.c -o darkhttpd`, and no install target. The recipe drives it
## without a configure step, naming the compiler it declares (the Makefile
## defaults to `cc`) and keeping upstream's `CFLAGS` (`-O`). The install
## edge re-runs the default target, which is up to date, and the post-install
## command copies the binary into the staged tree as `usr/bin/darkhttpd`,
## which is what nixpkgs's installPhase does too
## (`pkgs/by-name/da/darkhttpd`; it adds nothing else to the build). Spack
## has no darkhttpd package. Neither exposes a build option; upstream's
## only switches are `-DNO_IPV6` and `-DDEBUG`, which this recipe leaves
## unset.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DarkhttpdVersion* = "1.17"
  DarkhttpdTag* = "v" & DarkhttpdVersion
  DarkhttpdSourceRepository* = "https://github.com/emikulic/darkhttpd"
  DarkhttpdCommit* = "3075d35e1d2deb65ed8b079137c4ae1213de4b48"
    ## The commit tag `v1.17` names.
  DarkhttpdArchiveSha256* =
    "6186e91fd4bcb692a42ff80dae85fddd6ec9adfd1d3358535b9c19468c8fb1f6"
    ## SHA-256 of `git archive --format=tar` of `DarkhttpdCommit`.

  DarkhttpdMakeVars* = [
    "CC=gcc",
  ]
  DarkhttpdInstallCommand* =
    "mkdir -p \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin\" && " &
    "cp \"$REPRO_AUTOTOOLS_INSTALL_ROOT/../darkhttpd\" " &
    "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin/darkhttpd\""
    ## The staged install root is `<build dir>/out`, so the binary make
    ## built sits one level up.

  DarkhttpdNativeBuildDeps* = [
    "git",
    "make",
    "gcc >=11",
    "mkdir",
    "cp",
  ]

package darkhttpdSource:
  versions:
    "1.17":
      sourceRevision = DarkhttpdCommit
      sourceUrl = DarkhttpdSourceRepository
      sourceRepository = DarkhttpdSourceRepository

  fetch:
    gitUrl: DarkhttpdSourceRepository
    gitRevision: DarkhttpdCommit
    sha256: DarkhttpdArchiveSha256
    # `git archive` has no top-level directory.
    extractStrip: 0

  nativeBuildDeps:
    ## The fetch clones the tag's commit and archives it.
    "git"
    "make"
    "gcc >=11"
    ## The post-install command places the binary.
    "mkdir"
    "cp"

  buildDeps:
    discard

  config:
    discard

  executable darkhttpd:
    ## `usr/bin/darkhttpd`; it links only libc.
    discard

  build:
    setCurrentOwningPackageOverride("darkhttpdSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @DarkhttpdMakeVars,
        skipConfigure = true,
        # Upstream has no install target; the default target is already
        # built, and the post-install command stages the binary.
        installTarget = "all",
        postInstallCommands = @[DarkhttpdInstallCommand])
      discard pkg.executable("darkhttpd")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
