## hstr -- HSTR (HiSTory Recall) from source: the shell history search box
## for bash and zsh. An autotools C program on ncurses and readline.
##
## Version 3.3.0, upstream tag `v3.3`. The source is the release tarball
## upstream attaches to the GitHub release. It ships the generated
## `configure`, so the build runs no autoreconf. Upstream publishes no
## checksum file: the SHA-256 below was computed over the downloaded
## tarball (2026-12-10) and matches GitHub's digest for the asset.
##
## Build status: built in the cloud sandbox (V2), against the catalog's
## ncurses and readline built from their own recipes.
##
## Prior art: nixpkgs `pkgs/by-name/hs/hstr/package.nix` (autoreconfHook
## and pkg-config; readline, ncurses and gettext; no patches, no override
## arguments) and Spack `hstr/package.py` (ncurses and readline, no
## variants). This recipe follows their dependency set, with these
## differences:
##
## * No autoconf, automake or libtool: both of them build from the git tag,
##   which has no `configure`; the release tarball has one.
## * No gettext: `configure.ac` never calls it and nothing links it.
## * `ac_cv_file__tmp_hstr_ms_wsl=no` answers configure's probe for the
##   marker file `/tmp/hstr-ms-wsl`, so the build host's `/tmp` cannot
##   switch on the Windows Subsystem for Linux code paths.
## * `LIBS=-ltinfow`: the catalog's ncurses keeps terminfo in its own
##   library, as for nano.
## * `ac_cv_func_malloc_0_nonnull=yes` answers configure's `AC_FUNC_MALLOC`
##   probe. Its test program is linked with the readline and ncurses built
##   for this package, which the loader cannot find while configure runs,
##   so the probe fails and configure renames `malloc` to an `rpl_malloc`
##   that hstr does not provide. `malloc(0)` returns a pointer on glibc and
##   on macOS, so the answer is the one a working probe gives.
##
## Option `bashCompletion` mirrors upstream's `--with-bash-completion-dir`.
## On by default, as upstream's is: it installs the completion script as
## `share/bash-completion/completions/hstr` under the prefix, instead of
## wherever the build host's bash-completion `.pc` file points. Off passes
## `--without-bash-completion-dir`.
##
## `make install` also links `hh`, upstream's short alias, next to `hstr`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HstrVersion* = "3.3.0"
  HstrTag* = "v3.3"
  HstrTarballUrl* = "https://github.com/dvorka/hstr/releases/download/" &
    HstrTag & "/hstr-" & HstrVersion & "-tarball.tgz"
  HstrBashCompletionConfigKey* = "package.hstrSource.bashCompletion"
    ## The key of the `bashCompletion` configurable the `config:` block
    ## below declares.
  HstrBashCompletionDir* = "/usr/share/bash-completion/completions"
    ## Under the `/usr` prefix `autotools_package` installs into.

func hstrConfigureOptions*(bashCompletion: bool): seq[string] =
  ## The flags passed to upstream's `configure`, after `--prefix`.
  result = @[
    if bashCompletion: "--with-bash-completion-dir=" & HstrBashCompletionDir
    else: "--without-bash-completion-dir",
    "ac_cv_file__tmp_hstr_ms_wsl=no",
    "ac_cv_func_malloc_0_nonnull=yes",
    "LIBS=-ltinfow",
  ]

proc hstrBashCompletionRequested*(): bool =
  ## The `bashCompletion` configurable, `true` unless overridden.
  readConfigurable[bool](HstrBashCompletionConfigKey)

package hstrSource:
  versions:
    "3.3.0":
      sourceRevision = "v3.3"
      sourceUrl = "https://github.com/dvorka/hstr/releases/download/v3.3/hstr-3.3.0-tarball.tgz"
      sourceRepository = "https://github.com/dvorka/hstr"

  fetch:
    url: "https://github.com/dvorka/hstr/releases/download/v3.3/hstr-3.3.0-tarball.tgz"
    sha256: "2e030cb0575d57d7d4010602b9bbaa1e7362c11ad349b109f823fad30c69dd10"
    extractStrip: 1

  nativeBuildDeps:
    ## The generated `configure` runs awk and diff.
    "awk"
    "diff"
    "make"
    "gcc >=11"
    ## A hard requirement of upstream's `configure`, even though the
    ## libraries are found with `AC_CHECK_LIB`.
    "pkg-config"

  buildDeps:
    ## `<ncursesw/curses.h>` and libncursesw/libtinfow.
    "ncurses >=6.0"
    ## `<readline/history.h>` and libreadline.
    "readline >=8.0"

  config:
    ## Install the bash completion script under the prefix. On by default,
    ## as upstream's `--with-bash-completion-dir` is.
    bashCompletion: bool = true

  executable hstr:
    discard

  build:
    setCurrentOwningPackageOverride("hstrSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = hstrConfigureOptions(hstrBashCompletionRequested()))
      discard pkg.executable("hstr")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
    "readline >=8.0"
