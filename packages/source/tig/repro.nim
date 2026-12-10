## tig from source: the text-mode interface for git.
##
## Version 2.6.1, the latest stable release. The source is upstream's own
## release tarball, not a tag archive: it carries the generated `configure`
## and the prebuilt manual pages, so the build needs neither autoreconf nor
## asciidoc. Its SHA-256 is the one upstream publishes beside the tarball
## (`tig-2.6.1.tar.gz.sha256` on the release), and it matched the bytes
## downloaded on 2026-12-10.
##
## Build status: not built. Its configure, make and `repro_install` steps
## were replayed by hand on 2026-12-10 with the host's ncurses and readline:
## the six installed files appeared and the program reported `tig version
## 2.6.1`.
##
## The build follows Nixpkgs (`pkgs/by-name/ti/tig`) and Spack (`tig`):
## ncurses is required and readline is linked for the prompt's history and
## completion. PCRE is left out with `--without-pcre`, as both of them leave
## it out, so the regex library is the C library's and configure cannot pick
## up whatever PCRE the build host happens to have. Neither Nixpkgs nor Spack
## exposes a configuration switch for tig, so this recipe declares none.
##
## tig's Makefile is not generated: configure writes `config.make` and
## `config.h` beside it, so the build runs in the source tree. Upstream's
## `install-doc-man` would rebuild the manual pages with asciidoc, so a
## `repro_install` target installs the program, the shipped pages and the
## bash completion instead, the same files Nixpkgs installs.
##
## git is a runtime dependency only: tig runs `git` from PATH.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TigVersion* = "2.6.1"
  TigUrl* = "https://github.com/jonas/tig/releases/download/tig-" &
    TigVersion & "/tig-" & TigVersion & ".tar.gz"
  TigSha256* =
    "5adeabdcd93aa0423d618da8b878b53482bef6e0e9e1fe224acc0f18031fe91e"
  TigConfigureOptions* = @[
    "--without-pcre",
  ]
  TigInstallRule* =
    "printf '\\n.PHONY: repro_install\\n" &
    "repro_install: install\\n" &
    "\\ttools/install.sh data doc/tig.1 \"$(DESTDIR)$(mandir)/man1\"\\n" &
    "\\ttools/install.sh data doc/tigrc.5 \"$(DESTDIR)$(mandir)/man5\"\\n" &
    "\\ttools/install.sh data doc/tigmanual.7 \"$(DESTDIR)$(mandir)/man7\"\\n" &
    "\\tmkdir -p \"$(DESTDIR)$(prefix)/share/bash-completion/completions\"\\n" &
    "\\tcp contrib/tig-completion.bash " &
    "\"$(DESTDIR)$(prefix)/share/bash-completion/completions/tig\"\\n" &
    "' >> ./src/Makefile"

package tigSource:
  versions:
    "2.6.1":
      sourceRevision = "tig-" & TigVersion
      sourceUrl = TigUrl
      sourceRepository = "https://github.com/jonas/tig.git"

  fetch:
    url: "https://github.com/jonas/tig/releases/download/tig-2.6.1/tig-2.6.1.tar.gz"
    sha256: "5adeabdcd93aa0423d618da8b878b53482bef6e0e9e1fe224acc0f18031fe91e"
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "sed"
    "grep"
    "make"
    "gcc >=11"

  buildDeps:
    "ncurses >=6.0"
    "readline >=6.3"

  config:
    discard

  executable tig:
    discard

  build:
    setCurrentOwningPackageOverride("tigSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = TigConfigureOptions,
        installTarget = "repro_install",
        srcPatches = @[TigInstallRule],
        configureOutputFiles = @["config.make", "config.h"])
      discard pkg.executable("tig")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
    "readline >=6.3"
    "git"
