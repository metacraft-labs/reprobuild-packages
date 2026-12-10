## yadm from source: Yet Another Dotfiles Manager, a bash program that keeps
## the files of a home directory in a git repository whose work tree is
## `$HOME`, with alternate files per host, templates and encryption.
##
## * Source: upstream's tag archive for 3.5.0, the latest release
##   (https://github.com/yadm-dev/yadm/archive/refs/tags/3.5.0.tar.gz; the
##   tag names commit 7eabaee84c8bd9521e56966e5c88e7a435fdd9c7).
## * sha256: upstream publishes no checksum and no release asset, and the
##   archive host refused the session that added this recipe. The digest was
##   computed over the archive rebuilt from a clone of the tag
##   (`git archive --format=tar --prefix=yadm-3.5.0/ 3.5.0 | gzip -cn`), the
##   way GitHub builds it; the same method reproduces the digests this
##   catalog already pins for other tag archives. Homebrew pins the same
##   digest for the same URL, and the Nixpkgs hash of the tag's tree matches
##   the clone.
## * Build: there is nothing to compile. The upstream Makefile's default goal
##   pages its usage text through `less`, so the build goal is the `yadm`
##   script itself, which is already up to date. `make install` (with
##   `PREFIX=/usr`, which it requires) installs the script, the man page and
##   the docs with `contrib/`; an appended `repro_install` rule adds the bash,
##   zsh and fish completions upstream ships in `completion/`.
## * Runtime: yadm re-executes itself with `bash` from PATH and drives
##   `git`; its default template processor is awk. Encryption calls `gpg` or
##   `openssl`, and the optional template processors (`esh`, `j2`,
##   `envtpl`) are looked up on PATH when a template asks for them, so they
##   are not dependencies of the package.
## * Prior art: Nixpkgs `pkgs/by-name/ya/yadm/package.nix` at
##   f13cc2263db2091fb4650f8029eb334455cbde33 (3.5.0; `make install`, bash and
##   zsh completions, and resholve, which rewrites every external command to
##   a store path; its `withAwk`, `withEsh`, `withGpg` and `withOpenssl`
##   flags choose which of those programs resholve hard-wires). This recipe
##   does not rewrite the script, so yadm keeps finding those programs on
##   PATH and the flags have nothing to select; no option is declared. Spack
##   has no yadm package.
## * Tests: upstream's suite (`make test`) runs pytest inside upstream's
##   container image; it is not run here.
## * Verification: built in the cloud sandbox (V2), with `repro build` and
##   the host's GNU make 4.4.1 on PATH; the build-output test then ran
##   `yadm version` in a temporary home.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  YadmVersion* = "3.5.0"
  YadmCommit* = "7eabaee84c8bd9521e56966e5c88e7a435fdd9c7"
    ## The commit `refs/tags/3.5.0` names.
  YadmSourceUrl* =
    "https://github.com/yadm-dev/yadm/archive/refs/tags/3.5.0.tar.gz"
  YadmSourceSha256* =
    "2a15ed91238dd2f15db9905eb56702272c079ad9c37c505dfee69c6b5e9054b6"
  YadmSourceRepository* = "https://github.com/yadm-dev/yadm.git"
  YadmMakeVars* = [
    # `make install` refuses to run without a prefix.
    "PREFIX=/usr",
    # The script is the only thing to build, and it is up to date: this
    # keeps the default goal from paging the usage text through `less`.
    ".DEFAULT_GOAL=yadm",
  ]
  YadmInstallTarget* = "repro_install"
  YadmCompletions* = [
    ("completion/bash/yadm", "share/bash-completion/completions/yadm"),
    ("completion/zsh/_yadm", "share/zsh/site-functions/_yadm"),
    ("completion/fish/yadm.fish", "share/fish/vendor_completions.d/yadm.fish"),
  ]

proc yadmInstallRule*(): string =
  ## The `repro_install` rule appended to the upstream Makefile: upstream's
  ## `install`, then the shell completions. Appended once, so a configure
  ## step that runs again over the same extracted tree leaves it as it is.
  var rule = "\\n.PHONY: " & YadmInstallTarget & "\\n" &
    YadmInstallTarget & ": install\\n"
  for (source, target) in YadmCompletions:
    let dest = "$(DESTDIR)$(PREFIX)/" & target
    rule.add("\\tinstall -d \"$(dir " & dest & ")\"\\n")
    rule.add("\\tinstall -m 0644 " & source & " \"" & dest & "\"\\n")
  "grep -q '^" & YadmInstallTarget & ":' ./src/Makefile || printf '" & rule &
    "' >> ./src/Makefile"

package yadmSource:
  versions:
    "3.5.0":
      sourceRevision = YadmVersion
      sourceUrl = YadmSourceUrl
      sourceRepository = YadmSourceRepository

  fetch:
    url: "https://github.com/yadm-dev/yadm/archive/refs/tags/3.5.0.tar.gz"
    sha256: "2a15ed91238dd2f15db9905eb56702272c079ad9c37c505dfee69c6b5e9054b6"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "install-file"
    "cp"
    "grep"

  config:
    discard

  executable yadm:
    discard

  build:
    setCurrentOwningPackageOverride("yadmSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        makeVars = @YadmMakeVars,
        installTarget = YadmInstallTarget,
        srcPatches = @[yadmInstallRule()])
      discard pkg.executable("yadm")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "bash"
    "git"
    "awk"
