## discount, David Parsons' Markdown implementation in C, from the upstream
## release.
##
## `libmarkdown` implements Markdown with the common extensions (fenced
## code, tables, footnotes, definition lists, GitHub-style tags and
## checkboxes); `markdown` converts a document to HTML, `mkd2html` wraps the
## result in a complete HTML page and `makepage` writes an XHTML page.
##
## Source: the release tarball on the upstream homepage. Upstream publishes
## no checksum or signature for it, so the SHA-256 below was computed over
## the bytes downloaded from that URL. It equals the SHA-256 Homebrew's
## `discount` formula and FreeBSD's `textproc/discount` port pin for the
## same tarball.
##
## Build status: built in the cloud sandbox (V2). A path-mode `repro build`
## of this recipe with GCC 15.2 and GNU make 4.4 installed `markdown`, whose
## `-V` reports `discount 3.0.2.0 GHC=INPUT` (no branch), and it rendered a
## test document with the expected headings. `install.everything` also
## installs upstream's `theme` sample program, which the recipe does not
## publish as an artifact.
##
## Configure flags follow nixpkgs (`pkgs/by-name/di/discount`): a shared
## library, `--debian-glitch` (deterministic e-mail address mangling instead
## of a random one), the pkg-config file and `--h1-title` (a document's first
## heading becomes the page title), with the `install.everything` target
## for the sample programs and man pages. nixpkgs' `fix-configure-path.patch`
## is carried as a `sed` edit: `configure.inc` looks for `tr` in a fixed
## list of system directories before it parses any option, and the patch
## makes that lookup search `$PATH`.
##
## Two changes of this recipe's own:
## - `--container` drops the `ldconfig` call that `make install` otherwise
##   runs on the install directory, which would also rewrite the build
##   host's linker cache. nixpkgs builds skip that call as well, because
##   the Nix sandbox has no `ldconfig` in the directories configure searches.
## - `configure.sh` defines `HAS_GIT` when it finds `git`, and the build then
##   embeds the output of `git branch`, run in the build directory, in the
##   version string. Here the build directory sits inside the checkout of
##   this catalog, so that would print the catalog's branch; the probe is
##   removed before configuring.
##
## The upstream tests are not run (nixpkgs runs them; the build here has no
## check step). Spack has no discount package and nixpkgs no override
## arguments, so the recipe offers no configurables.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DiscountVersion* = "3.0.2.0"
  DiscountSourceUrl* =
    "https://www.pell.portland.or.us/~orc/Code/discount/discount-" &
    DiscountVersion & ".tar.bz2"
  DiscountSourceHash* =
    "4747d9e745c2bb6fc0f2cf24ebf27d8f5cc61d08c01fafa54db419b604f1b674"
  DiscountSourceRepository* = "https://github.com/Orc/discount"
  DiscountConfigureOptions* = [
    "--shared",
    "--debian-glitch",
    "--pkg-config",
    "--h1-title",
    "--container",
  ]
  DiscountInstallTarget* = "install.everything"
  DiscountConfigurePath* =
    "sed -i -e 's|^ac_default_path=.*|ac_default_path=$PATH|' src/configure.inc"
    ## nixpkgs' `fix-configure-path.patch`: the `tr` lookup that runs before
    ## option parsing searches `$PATH` instead of fixed system directories.
  DiscountDropGitProbe* =
    "sed -i -e '/AC_PROG git/d' src/configure.sh"
    ## Removes the `HAS_GIT` probe, so the version string never carries
    ## the branch of whatever git work tree the build runs in.
  DiscountNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
    "awk",
  ]

package discountSource:
  versions:
    "3.0.2.0":
      sourceRevision = "v" & DiscountVersion
      sourceUrl = DiscountSourceUrl
      sourceRepository = DiscountSourceRepository

  fetch:
    url: DiscountSourceUrl
    sha256: DiscountSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## Applies the two source edits before configuring.
    "sed"
    ## The generated `librarian.sh` reads the library version with `awk`.
    "awk"

  buildDeps:
    ## libc only.
    discard

  config:
    discard

  library libMarkdown:
    ## `libmarkdown.so`, `mkdio.h` and `libmarkdown.pc`.
    discard

  executable markdown:
    ## Converts Markdown to HTML.
    discard

  executable mkd2html:
    ## Converts Markdown to a complete HTML page.
    discard

  executable makepage:
    ## Converts Markdown to a complete XHTML page.
    discard

  build:
    setCurrentOwningPackageOverride("discountSource")
    try:
      # `configure.sh` sources `./configure.inc` and writes its Makefile
      # beside the sources, so it runs in the source tree.
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureScriptName = "configure.sh",
        configureOptions = @DiscountConfigureOptions,
        installTarget = DiscountInstallTarget,
        srcPatches = @[DiscountConfigurePath, DiscountDropGitProbe])
      discard pkg.library("libMarkdown")
      discard pkg.executable("markdown")
      discard pkg.executable("mkd2html")
      discard pkg.executable("makepage")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
