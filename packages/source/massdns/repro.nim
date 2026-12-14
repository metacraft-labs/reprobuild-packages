## massdns built from its upstream release tag.
##
## massdns is a stub resolver for bulk lookups: it reads a list of names and
## sends their queries, through a list of resolvers, from one epoll loop. It
## is a single C file with no library dependencies.
##
## ## What the version pins
##
## 1.1.0, the newest tag. Upstream publishes no release assets and no
## checksums, so the fetch pins GitHub's tag archive. Its SHA-256 was computed
## over bytes downloaded here. It matches the digest Homebrew's formula
## records for the same archive, and the one Kali records in
## `massdns_1.1.0-0kali2.dsc` for its unmodified `massdns_1.1.0.orig.tar.gz`
## (that tarball was downloaded and is byte-identical). Upstream's default
## branch has fixes since the tag, among them a `DESTDIR`-aware install; this
## recipe pins the released tag and carries its own install target instead.
##
## ## How it builds
##
## A plain Makefile, no configure step. Its `all` target is the Linux build
## (`-DHAVE_EPOLL -DHAVE_SYSINFO`). It stamps the revision with
## `git describe`, which a tarball build cannot run, so `PROJECT_FLAGS` is
## overridden on the make command line with the tag, as Nixpkgs does
## (`pkgs/by-name/ma/massdns/package.nix`: the same `PROJECT_FLAGS`, and the
## `all` target on Linux). Spack has no massdns package. The upstream
## `install` target ignores `DESTDIR` and puts the man page under `man/`, so a
## `repro_install` target is appended that stages the binary and the man page
## under `$(DESTDIR)/usr`, the man page in `share/man` (the layout Nixpkgs'
## fixup and Kali's packaging both arrive at).
##
## Status: built on Linux x86_64 on 2026-12-14 with a path-mode `repro
## build` of this recipe (gcc 15.3). `massdns --version` printed
## `massdns v1.1.0`, and the man page is staged at
## `usr/share/man/man1/massdns.1`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MassdnsVersion* = "1.1.0"
  MassdnsTag* = "v" & MassdnsVersion
  MassdnsSourceUrl* =
    "https://github.com/blechschmidt/massdns/archive/refs/tags/" &
      MassdnsTag & ".tar.gz"
  MassdnsSourceHash* =
    "93b14431496b358ee9f3a5b71bd9618fe4ff1af8c420267392164f7b2d949559"
  MassdnsSourceRepository* = "https://github.com/blechschmidt/massdns"
  MassdnsMakeVars* = [
    # The C string literal the binary reports from `--version`. The single
    # quotes are for the shell make runs the compile line in.
    "PROJECT_FLAGS=-DMASSDNS_REVISION='\"" & MassdnsTag & "\"'",
  ]
  MassdnsInstallTarget* = "repro_install"
  MassdnsNativeBuildDeps* = [
    "awk",
    "diff",
    "make",
    "gcc >=11",
    "grep",
    "mkdir",
    "cp",
    "chmod",
  ]

package massdnsSource:
  versions:
    "1.1.0":
      sourceRevision = MassdnsTag
      sourceUrl = MassdnsSourceUrl
      sourceRepository = MassdnsSourceRepository

  fetch:
    url: MassdnsSourceUrl
    sha256: MassdnsSourceHash
    # A GitHub tag archive wraps its tree in one `massdns-1.1.0` directory.
    extractStrip: 1

  nativeBuildDeps:
    ## The tools the constructor's configure step names, as in the other
    ## recipes that drive a plain Makefile through `autotools_package`.
    "awk"
    "diff"
    "make"
    "gcc >=11"
    ## `grep` guards the appended install target against a second append.
    "grep"
    ## The `all` target creates `bin/`; the appended install target creates
    ## the staging directories, copies and sets modes.
    "mkdir"
    "cp"
    "chmod"

  config:
    discard

  executable massdns:
    discard

  build:
    setCurrentOwningPackageOverride("massdnsSource")
    try:
      let installTarget =
        "grep -q '^" & MassdnsInstallTarget & ":' src/Makefile || " &
        "printf '%b\\n' '' '.PHONY: " & MassdnsInstallTarget & "' '" &
        MassdnsInstallTarget & ":' " &
        "'\\tmkdir -p $(DESTDIR)/usr/bin $(DESTDIR)/usr/share/man/man1' " &
        "'\\tcp bin/massdns $(DESTDIR)/usr/bin/massdns' " &
        "'\\tchmod 0755 $(DESTDIR)/usr/bin/massdns' " &
        "'\\tcp doc/massdns.1 $(DESTDIR)/usr/share/man/man1/massdns.1' " &
        "'\\tchmod 0644 $(DESTDIR)/usr/share/man/man1/massdns.1' " &
        ">> src/Makefile"
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @MassdnsMakeVars,
        skipConfigure = true,
        installTarget = MassdnsInstallTarget,
        srcPatches = @[installTarget])
      discard pkg.executable("massdns")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
