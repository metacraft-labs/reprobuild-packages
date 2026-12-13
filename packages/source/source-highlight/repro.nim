## GNU Source-highlight, the source code colourizer, from the GNU release
## tarball.
##
## `source-highlight` renders source code as HTML, XHTML, LaTeX, ANSI
## terminal escapes and other formats, from language definitions for about
## a hundred languages; AsciiDoc runs it for `[source]` blocks. The same
## engine is the C++ library `libsource-highlight`, with its headers and
## `source-highlight.pc`. Upstream's shell scripts (`src-hilite-lesspipe.sh`
## for `less`, `source-highlight-esc.sh`, `cpp2html` and `java2html`) are
## installed but not published: configure writes the build's `bash` into
## their `#!` lines, and the `less` script hands archives to Debian's
## `lesspipe`, which the catalog's `less` does not provide.
##
## The build is upstream's Autotools one, against the catalog's Boost:
## Source-highlight compiles its language definitions to Boost.Regex
## expressions and links `libboost_regex`. Configure is given the catalog
## Boost's install prefix (`--with-boost`): it takes Boost's headers from
## its `include` and adds its `lib` to the link flags, so
## `--with-boost-regex=boost_regex` links that directory's
## `libboost_regex` ahead of any other Boost on the environment's library
## path (a developer shell's, for one). Given a prefix, configure also skips
## its search of `/usr`, `/usr/local`, `/opt` and `/opt/local`, so a Boost
## installed on the build host is never used either.
##
## Configure's `--prefix=/usr` compiles `/usr/share/source-highlight` in as
## the data directory (language definitions, output formats and styles),
## and the catalog installs the tree elsewhere. Source-highlight reads the
## data directory from `--data-dir`, else `SOURCE_HIGHLIGHT_DATADIR`, else
## the `datadir` of `~/.source-highlight/source-highlight.conf`, else the
## compiled-in one. `source-highlight` alone also looks in the
## `share/source-highlight` beside its executable, and only when it was
## started by a path, not by a name found on `PATH`. So after `make
## install`, the two programs that read the data directory,
## `source-highlight` and `source-highlight-settings`, move to `libexec/`,
## and a `sh` wrapper takes each one's place in `bin/`. The wrapper resolves
## its own path with `readlink -f`, through any symbolic links, exports
## `SOURCE_HIGHLIGHT_DATADIR` as the `share/source-highlight` beside the
## `bin` directory it is installed in, unless the caller set it, and runs
## the program by its path. It exits with status 127 when it was started
## by a name without a `/` or does not resolve to `bin/<program>`. The
## variable comes before a configuration file's `datadir`, such as the
## compiled-in one that `source-highlight-settings` writes into a new file,
## so the wrapped programs read the data of their own tree. `check-regexp`
## reads no data files.
##
## Two adjustments:
##
## * Upstream commit 904949c9 ("Remove "throw" specifications", 2020)
##   drops the dynamic exception specification of `readFile`, which C++17,
##   the default of every GCC from 11 on, rejects. It is two lines, applied
##   with `sed` before configure. Nixpkgs and Spack fetch the same commit.
## * Bash completion goes to `share/bash-completion/completions`, Nixpkgs'
##   `--with-bash-completion` choice, not `etc/bash_completion.d`.
##
## Prior art: nixpkgs `pkgs/by-name/so/source-highlight` (boost,
## `--with-boost`, the patch above and two test-only ones, `make check`)
## and Spack `source_highlight` (`boost+exception+regex`, `--with-boost`,
## the patch above). Both install into the prefix they configure, so the
## compiled-in data directory is where the files are and neither wraps a
## program. This recipe does not run `make check`, so it needs neither test-only
## patch (upstream's ab9fe5cb for GCC 12 and Clang 13, and Nixpkgs' rename
## for GCC 16). Neither exposes a build option to mirror; configure's
## optional `--with-doxygen` API documentation stays off, its default.
##
## Digest: computed over the tarball downloaded from ftp.gnu.org on
## 2026-12-10, whose detached signature (`.sig`) verifies with the GNU
## keyring (key E9FE8AE950CB07F5BEB2E805036A75309D33E5B5, Tom Tromey). GNU
## publishes no checksum file; the SHA-256 equals the one Nixpkgs and Spack
## record for this release. Status: built in the cloud sandbox (V2);
## started by name from `PATH`, with the build host's
## `/usr/share/source-highlight` moved aside, it converted C to HTML.

import std/[sequtils, strutils]

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  SourceHighlightVersion* = "3.1.9"
  SourceHighlightSourceUrl* =
    "https://ftp.gnu.org/gnu/src-highlite/source-highlight-3.1.9.tar.gz"
  SourceHighlightSourceHash* =
    "3a7fd28378cb5416f8de2c9e77196ec915145d44e30ff4e0ee8beb3fe6211c91"
  SourceHighlightSourceRepository* =
    "https://git.savannah.gnu.org/git/src-highlite.git"
  SourceHighlightPatches* = [
    # Upstream commit 904949c9026cb772dc93fbe0947a252ef47127f4.
    "sed -i 's/ throw (IOException)//' " &
      "./src/lib/srchilite/fileutil.h ./src/lib/srchilite/fileutil.cc",
  ]

  SourceHighlightWrappedPrograms* = ["source-highlight",
                                     "source-highlight-settings"]
    ## The programs that read the data directory, each run by a wrapper.

proc sourceHighlightWrapperLines*(program: string): seq[string] =
  ## The lines of the `bin/<program>` wrapper; none holds a single quote,
  ## as the post-install command quotes each with them.
  @[
    "#!/bin/sh",
    "# Runs ../libexec/" & program & " with the data directory of its tree.",
    "case $0 in */*) ;; *) exit 127 ;; esac",
    "SOURCE_HIGHLIGHT_SELF=$(readlink -f -- \"$0\") || exit 127",
    "[ -f \"$SOURCE_HIGHLIGHT_SELF\" ] || exit 127",
    "case $SOURCE_HIGHLIGHT_SELF in */bin/" & program &
      ") ;; *) exit 127 ;; esac",
    "SOURCE_HIGHLIGHT_PREFIX=${SOURCE_HIGHLIGHT_SELF%/bin/" & program & "}",
    "export SOURCE_HIGHLIGHT_DATADIR=\"${SOURCE_HIGHLIGHT_DATADIR:-" &
      "$SOURCE_HIGHLIGHT_PREFIX/share/source-highlight}\"",
    "exec \"$SOURCE_HIGHLIGHT_PREFIX/libexec/" & program & "\" \"$@\"",
  ]

proc sourceHighlightWrapperCommand*(program: string): string =
  ## The post-install command that moves the installed `bin/<program>` to
  ## `libexec/` and writes its wrapper in its place. Run again over a tree
  ## it has wrapped, it finds the wrapper's first two lines in
  ## `bin/<program>`, moves nothing and writes the wrapper again.
  let lines = sourceHighlightWrapperLines(program)
  let bin = "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin/" & program & "\""
  let libexec = "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/libexec\""
  "l1=; l2=; { IFS= read -r l1; IFS= read -r l2; } < " & bin & " || :; " &
    "if [ \"$l1\" != '" & lines[0] & "' ] || " &
    "[ \"$l2\" != '" & lines[1] & "' ]; then mkdir -p " & libexec & "; " &
    "mv " & bin & " " & libexec & "/; fi; printf '%s\\n' " &
    lines.mapIt("'" & it & "'").join(" ") & " > " & bin & "; chmod 755 " & bin

proc sourceHighlightConfigureOptions*(boostPrefix: string): seq[string] =
  ## The configure flags, given the install prefix of the catalog's Boost.
  @[
    "--disable-static",
    "--with-boost=" & boostPrefix,
    "--with-boost-regex=boost_regex",
    "--with-bash-completion=/usr/share/bash-completion/completions",
  ]

package sourceHighlightSource:
  versions:
    "3.1.9":
      sourceRevision = SourceHighlightVersion
      sourceUrl = SourceHighlightSourceUrl
      sourceRepository = SourceHighlightSourceRepository

  fetch:
    url: SourceHighlightSourceUrl
    sha256: SourceHighlightSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The source adjustment edits two files in place.
    "sed"
    # Libtool's configure probes and config.status require these utilities.
    "awk"
    "diff"
    ## The post-install step moves two programs and writes their wrappers.
    "mkdir"
    "mv"
    "chmod"

  buildDeps:
    ## Boost.Regex: headers and `libboost_regex`.
    "boost >=1.33.1"

  config:
    discard

  library libsourceHighlight:
    ## `libsource-highlight.so`, the highlighting engine.
    discard

  executable `source-highlight`:
    discard

  executable `source-highlight-settings`:
    ## Writes the user's `~/.source-highlight/source-highlight.conf`.
    discard

  executable `check-regexp`:
    ## Tests a regular expression the way the language definitions use it.
    discard

  build:
    setCurrentOwningPackageOverride("sourceHighlightSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = sourceHighlightConfigureOptions(
          sourcePackageInstallPath("boost", "usr")),
        srcPatches = @SourceHighlightPatches,
        postInstallCommands = SourceHighlightWrappedPrograms.mapIt(
          sourceHighlightWrapperCommand(it)))
      discard pkg.library("libsourceHighlight")
      discard pkg.executable("source-highlight")
      discard pkg.executable("source-highlight-settings")
      discard pkg.executable("check-regexp")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `libboost_regex`, and the C++ runtime of the compiler that built it.
    "boost >=1.33.1"
    "gcc >=11"
    ## The wrappers resolve their own path.
    "readlink"
