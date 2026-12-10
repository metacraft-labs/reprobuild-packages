## `jo` built from the upstream 1.9 release source distribution.
##
## jo builds JSON objects and arrays from shell arguments
## (`jo name=jo n=17 parser=false` prints `{"name":"jo","n":17,"parser":false}`),
## the producing half of the structured-data tools the catalog carries next to
## jq. It is C with an autotools build and no library dependency beyond libc
## and libm, so `from-source-autotools` covers it as it covers jq.
##
## ## Why the release tarball and not the git tag
##
## The release tarball (`jo-1.9.tar.gz`, a GitHub release asset) carries the
## generated `configure` and `Makefile.in`, and the prebuilt man page `jo.1`.
## The git tag carries none of them: building from it needs `autoreconf` and
## `pandoc` (nixpkgs builds the tag with `autoreconfHook` and `pandoc` for
## exactly this reason). `configure` only looks for `pandoc` to REBUILD
## `jo.1`; `ac_cv_path_PANDOC=` below pins that lookup to "absent", so the
## shipped page is installed whatever the host's PATH holds. The tarball's
## timestamps keep every generated file newer than its source, so make never
## asks for autoconf or automake either.
##
## ## Digest and build status
##
## Upstream publishes no checksum or signature for 1.9. The SHA-256 below was
## computed over the tarball downloaded from the GitHub release URL on
## 2026-12-10 (200,414 bytes).
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on 2026-12-10, whose `jo -v` reports `jo 1.9`; it links libc and libm only.
##
## ## Options
##
## Upstream's `configure` has no feature switches; its only knobs are the
## `PANDOC` and `bashcompdir` variables, both set below. Nixpkgs exposes no
## override arguments for jo, and Spack has no jo package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  JoVersion* = "1.9"
  JoSourceUrl* =
    "https://github.com/jpmens/jo/releases/download/" & JoVersion &
    "/jo-" & JoVersion & ".tar.gz"
  JoSourceSha256* =
    "0195cd6f2a41103c21544e99cd9517b0bce2d2dc8cde31a34867977f8a19c79f"

package joSource:
  versions:
    "1.9":
      sourceRevision = JoVersion
      sourceUrl = JoSourceUrl
      sourceRepository = "https://github.com/jpmens/jo.git"

  fetch:
    url: JoSourceUrl
    sha256: JoSourceSha256
    # The tarball wraps its tree in one `jo-1.9/` directory.
    extractStrip: 1

  nativeBuildDeps:
    # Compiler and release-tarball build driver.
    "gcc >=11"
    "make >=4"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    # Configure probes and the Makefile's generated-file rules.
    "find"
    "sed"
    "grep"
    "cmp"
    "diff"
    "awk"
    # Artifact staging and runtime-path normalization. `mv` above also
    # renames the zsh completion to `_jo` in upstream's install hook.
    "cp"
    "chmod"
    "patchelf"

  config:
    discard

  executable jo:
    discard

  build:
    setCurrentOwningPackageOverride("joSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @[
          # `pandoc` is only used to regenerate `jo.1` from `jo.pandoc`, and
          # the tarball ships `jo.1`. An empty cached result makes configure
          # skip the PATH search, so a host `pandoc` cannot switch the
          # regeneration rule on.
          "ac_cv_path_PANDOC=",
          # Upstream asks pkg-config for bash-completion's directory and
          # otherwise falls back to `${sysconfdir}/bash_completion.d`, which
          # under the constructor's `--prefix=/usr` is
          # `/usr/etc/bash_completion.d`. Name the XDG location under that
          # prefix instead, where bash-completion and `repro home apply`
          # look. The zsh function already lands in
          # `share/zsh/site-functions/_jo`.
          "bashcompdir=/usr/share/bash-completion/completions",
          "--disable-dependency-tracking",
        ])
      discard pkg.executable("jo")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
