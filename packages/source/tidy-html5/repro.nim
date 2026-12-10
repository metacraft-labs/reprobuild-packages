## `tidy-html5` (HTML Tidy) built from its upstream 5.8.0 tag.
##
## HTML Tidy checks HTML for errors, reports them, and rewrites the markup
## cleaned up and indented. This recipe builds the `tidy` command and the
## `libtidy` library it is built on, with upstream's CMake project.
##
## ## What the version pins, and where the digest comes from
##
## 5.8.0, upstream's newest release; the `5.9.x-next` tags are development
## snapshots. Upstream's own download page links its source as the GitHub
## tag archive and publishes no checksum for it, so the fetch pins that
## archive by the SHA-256 Homebrew records for the same URL.
##
## The network this recipe was written from refused GitHub archive
## downloads, so the digest was checked without downloading the URL: the
## archive was rebuilt from the upstream tag with `git archive` (the same
## command reproduces the digest this catalog records for shfmt's 3.12.0
## tag archive byte for byte), and the rebuilt archive has this digest.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this
## recipe from that rebuilt archive, which the fetch step verified against
## the digest below, then `tidy --version` and a run over a broken page.
##
## ## Prior art, and what this recipe mirrors
##
## nixpkgs (`pkgs/by-name/ht/html-tidy`) and Homebrew build 5.8.0 with
## upstream's defaults: a shared and a static `libtidy`, and `tidy` linked
## statically against the latter. Both deal with CMake 4 refusing the
## project's `cmake_minimum_required(VERSION 2.8.12)`: nixpkgs edits that
## line to 3.5, Homebrew sets `CMAKE_POLICY_VERSION_MINIMUM=3.5`. This
## recipe takes Homebrew's route, a cache variable rather than an edit, so
## the source tree is used as fetched; it is ignored by a CMake older than
## 4. Spack (`tidy_html5`) has no 5.8.0 and no variants.
##
## nixpkgs also generates the man page, with `xsltproc` (libxslt) and by
## running the freshly built `tidy`, which is what its one patch (upstream
## commit e9aa038b, "Cross-compilation support") works around in a cross
## build. This recipe does not build the man page: the catalog has no
## `xsltproc` recipe, and the build must not depend on whether the host
## happens to have one, so `XSLTPROC_FOUND` is preset to `OFF`, which makes
## upstream's `find_program` skip the search. With no man page nothing
## runs the built binary during the build, and the patch has nothing to do.
## `tidy -help` and `tidy -help-config` carry the same text.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TidyHtml5Version* = "5.8.0"
  TidyHtml5SourceUrl* =
    "https://github.com/htacg/tidy-html5/archive/refs/tags/" &
      TidyHtml5Version & ".tar.gz"
  TidyHtml5SourceSha256* =
    "59c86d5b2e452f63c5cdb29c866a12a4c55b1741d7025cf2f3ce0cde99b0660e"

  TidyHtml5CacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    # CMake 4 refuses the project's 2.8.12 minimum without this; see the
    # module header.
    "CMAKE_POLICY_VERSION_MINIMUM=3.5",
    # Upstream's defaults, stated so a change of default upstream is a
    # visible change here: the shared and static library, the console
    # command linked statically, the translations compiled in.
    "BUILD_SHARED_LIB=ON",
    "TIDY_CONSOLE_SHARED=OFF",
    "SUPPORT_CONSOLE_APP=ON",
    "SUPPORT_LOCALIZATIONS=ON",
    # No man page: `find_program` keeps a preset value, so the build is the
    # same whether or not the host has `xsltproc`.
    "XSLTPROC_FOUND=OFF",
  ]

package tidyHtml5Source:
  versions:
    "5.8.0":
      sourceRevision = TidyHtml5Version
      sourceUrl = TidyHtml5SourceUrl
      sourceRepository = "https://github.com/htacg/tidy-html5"

  fetch:
    url: TidyHtml5SourceUrl
    sha256: TidyHtml5SourceSha256
    # A GitHub tag archive wraps its tree in one `tidy-html5-5.8.0/`
    # directory.
    extractStrip: 1

  nativeBuildDeps:
    # The cache variable above lets CMake 4 configure the project; CMake
    # 3.5 is the oldest whose policies it then asks for.
    "cmake >=3.5"
    "ninja >=1.10"
    # The library and the command are C. Upstream's bare `project()` also
    # enables C++, so configure probes the toolchain's C++ compiler too,
    # though nothing in this build is C++.
    "gcc >=11"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # Install-tree staging and runtime-path normalization.
    "find"
    "sed"
    "grep"
    "cp"
    "chmod"
    "ln"
    "patchelf"

  config:
    discard

  executable tidy:
    discard

  library libtidy:
    discard

  build:
    setCurrentOwningPackageOverride("tidyHtml5Source")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @TidyHtml5CacheVars)
      discard pkg.executable("tidy")
      discard pkg.library("libtidy")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
