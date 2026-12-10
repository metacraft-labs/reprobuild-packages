## GNU Source-highlight, the source code colourizer, from the GNU release
## tarball.
##
## `source-highlight` renders source code as HTML, XHTML, LaTeX, ANSI
## terminal escapes and other formats, from language definitions for about
## a hundred languages. AsciiDoc runs it for `[source]` blocks, and
## `less` runs it through `src-hilite-lesspipe.sh` (set `LESSOPEN` to
## `| src-hilite-lesspipe.sh %s`). The same engine is the C++ library
## `libsource-highlight`, with its headers and `source-highlight.pc`.
##
## The build is upstream's Autotools one, against the catalog's Boost:
## Source-highlight compiles its language definitions to Boost.Regex
## expressions and links `libboost_regex`. Its configure finds Boost's
## headers through the compiler's include path and, given
## `--with-boost-regex=boost_regex`, links the library from the linker's
## search path; without that option it looks for the library only below
## `--with-boost`'s prefix, which a catalog build does not know.
##
## Three adjustments:
##
## * Upstream commit 904949c9 ("Remove "throw" specifications", 2020)
##   drops the dynamic exception specification of `readFile`, which C++17,
##   the default of every GCC from 11 on, rejects. It is two lines, applied
##   with `sed` before configure. Nixpkgs and Spack fetch the same commit.
## * Without `--with-boost`, configure looks for a Boost under `/usr`,
##   `/usr/local`, `/opt` and `/opt/local` and puts the first it finds
##   ahead of the compiler's search paths. A second `sed` empties that
##   list, so a Boost on the build host never displaces the catalog's.
##   Nixpkgs and Spack avoid the search by naming their Boost's prefix.
## * Bash completion goes to `share/bash-completion/completions`, Nixpkgs'
##   `--with-bash-completion` choice, not `etc/bash_completion.d`.
##
## Prior art: nixpkgs `pkgs/by-name/so/source-highlight` (boost,
## `--with-boost`, the patch above and two test-only ones, `make check`)
## and Spack `source_highlight` (`boost+exception+regex`, the patch above).
## This recipe does not run `make check`, so it needs neither test-only
## patch (upstream's ab9fe5cb for GCC 12 and Clang 13, and Nixpkgs' rename
## for GCC 16). Neither exposes a build option to mirror; configure's
## optional `--with-doxygen` API documentation stays off, its default.
##
## Digest: computed over the tarball downloaded from ftp.gnu.org on
## 2026-12-10, whose detached signature (`.sig`) verifies with the GNU
## keyring (key E9FE8AE950CB07F5BEB2E805036A75309D33E5B5, Tom Tromey). GNU
## publishes no checksum file; the SHA-256 equals the one Nixpkgs and Spack
## record for this release. Status: built in the cloud sandbox (V2).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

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
    # No Boost from the build host: configure's two searches of these
    # directories become empty loops.
    "sed -i 's|in /usr /usr/local /opt /opt/local ;|in ;|' ./src/configure",
  ]
  SourceHighlightConfigureOptions* = [
    "--disable-static",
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
    ## The source adjustments edit three files in place.
    "sed"
    # Libtool's configure probes and config.status require these utilities.
    "awk"
    "diff"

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
        configureOptions = @SourceHighlightConfigureOptions,
        srcPatches = @SourceHighlightPatches)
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
