## GNU parallel built from the upstream 20261122 release tarball.
##
## GNU parallel runs shell jobs in parallel on one or more machines. It is a
## Perl program; the build installs `parallel` (with `sem` as a symlink to
## it), `parcat`, `parset`, `parsort`, `niceload`, `sql`, the `env_parallel`
## shell integrations, the manual pages and shell completions.
##
## ## Source and digest
##
## The release tarball from ftp.gnu.org. Upstream publishes no checksum, only
## a detached OpenPGP signature (`.sig`), so the SHA-256 below was computed
## over bytes downloaded for this recipe; that download's signature verifies
## under the maintainer's key in the GNU keyring (`gnu-keyring.gpg`).
##
## Build status: not built.
##
## ## Build shape
##
## Autotools from the release tarball, with upstream's defaults, as Nixpkgs
## and Spack build it. The tarball ships the manual pages, HTML, texinfo and
## PDF documentation already generated, so no `pod2man` or `pod2html` runs.
##
## Two things the install needs beyond a compiler-less autotools build:
##
## * `perl`: the install's `install-data-hook` runs the freshly installed
##   `parallel --shell-completion bash` to write the bash completion.
## * `bash`: the generated Makefiles set `SHELL = /bin/bash`.
##
## GNU parallel is distinct from the `parallel` command moreutils ships; the
## moreutils recipe in this catalog does not install that one, so the two
## packages do not collide.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ParallelVersion* = "20261122"
  ParallelSourceUrl* =
    "https://ftp.gnu.org/gnu/parallel/parallel-" & ParallelVersion &
      ".tar.bz2"
  ParallelSourceSha256* =
    "95d3f68a482561c68fbc1a136b7e10098b7068493451b53380b322388403aa6f"
  ParallelSourceRepository* = "https://git.savannah.gnu.org/git/parallel.git"
  ParallelNativeBuildDeps* = [
    "make",
    "bash >=5.2",
    "perl >=5.32",
    "bzip2",
  ]
  ParallelRuntimeDeps* = [
    "perl >=5.32",
    "procps",
  ]

package parallelSource:
  versions:
    "20261122":
      sourceRevision = ParallelVersion
      sourceUrl = ParallelSourceUrl
      sourceRepository = ParallelSourceRepository

  fetch:
    url: ParallelSourceUrl
    sha256: ParallelSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## The generated Makefiles run their recipes with `/bin/bash`.
    "bash >=5.2"
    ## The install runs the installed `parallel` to write the completion.
    "perl >=5.32"
    ## The release tarball is bzip2-compressed.
    "bzip2"

  config:
    discard

  executable parallel:
    ## `parallel`; `sem` is installed beside it as a symlink.
    discard

  executable parcat:
    discard

  executable parsort:
    discard

  executable niceload:
    discard

  build:
    setCurrentOwningPackageOverride("parallelSource")
    try:
      let pkg = autotools_package(srcDir = "./src")
      for name in ["parallel", "parcat", "parsort", "niceload"]:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## Every command is Perl. `parallel` reads the process table with `ps`
    ## (procps) for `--memfree`, `--load` and job termination, which is why
    ## Nixpkgs puts procps on its wrapper's PATH.
    "perl >=5.32"
    "procps"
