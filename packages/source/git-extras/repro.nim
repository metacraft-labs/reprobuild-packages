## git-extras from source: upstream's `make install` of its 78 `git-*`
## scripts, their man pages and the bash, zsh and fish completions.
##
## Version 7.5.0 (tag `7.5.0`, commit 2bdeb59a). Upstream publishes no
## checksum and no archive other than GitHub's tag archive. The SHA-256
## below is of that archive: Debian's `git-extras_7.5.0.orig.tar.gz`
## (7.5.0-1), downloaded here on 2026-12-10, has the same bytes, as does the
## archive rebuilt from the tag with `git archive --prefix=git-extras-7.5.0/
## 7.5.0 | gzip -n`, and Homebrew pins the same digest for the URL. The
## GitHub archive URL itself did not answer from the sandbox that wrote this
## recipe.
##
## Build status: built in the cloud sandbox (V2). The archive above was
## placed in the fetch cache first, so that build checked its digest but
## did not download it.
##
## ## The install
##
## Nothing is compiled. Upstream's Makefile has no build step of its own:
## its default target is `install`, which first runs
## `./check_dependencies.sh` (it refuses to go on without `column`, from
## util-linux) and then assembles every command from its script and the
## shared helpers under `helper/`, through a temporary file, into `bin/`. The
## tarball carries the man pages prebuilt, so `ronn` is not needed. The
## recipe runs that install on a scratch copy of the source inside `$out`,
## because the install reads its inputs relative to the working directory,
## and removes the copy afterwards. It passes:
##
## * `PREFIX=$out` and `SYSCONFDIR=$out/share`, as nixpkgs and Fedora do,
##   so the bash completion lands in `share/bash-completion/completions`
##   rather than in `etc/`;
## * `SKIP_CONFLICT_CHECK=yes`, because the install otherwise stops to ask
##   about every command that clashes with a git alias in the git
##   configuration of the user running the build;
## * `TMPDIR` inside the scratch copy, because the Makefile never removes
##   its temporary file.
##
## Then, as nixpkgs does, upstream's zsh completion goes to
## `share/zsh/site-functions/_git_extras`; unlike nixpkgs, the recipe also
## installs the fish completion upstream ships, in fish's
## `vendor_completions.d`. Upstream's install only prints a hint for those
## two. The scripts carry no build path: they start with `#!/usr/bin/env
## bash`, and the install tree can move.
##
## ## Running it
##
## Every command needs bash and git. Some need more from the host, as
## upstream's `Installation.md` lists: `column` (util-linux), `awk`, `find`
## and `tput` for several commands, `curl` for `git fork`, `git ignore-io`
## and `git pull-request`, `rsync` for `git scp`. Those stay undeclared: the
## catalog's util-linux recipe does not build `column` yet, and declaring
## the others would realize them for every user of the scripts that never
## run those commands. `git summary` also needs a UTF-8 locale: it passes
## `column` a multibyte separator, which `column` rejects in the C locale.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/gi/git-extras/package.nix` (7.5.0;
## `dontBuild`, `installFlags = PREFIX=$out SYSCONFDIR=$out/share`, column
## and which as native build inputs, the zsh completion in postInstall, no
## patches, no override arguments). Spack does not package it.

import repro_project_dsl

const
  GitExtrasVersion* = "7.5.0"
  GitExtrasSourceUrl* =
    "https://github.com/tj/git-extras/archive/refs/tags/" & GitExtrasVersion &
      ".tar.gz"
  GitExtrasSourceHash* =
    "bcfe0eabdccc806e53a10130fed6fb02373720ddeb670eecc5cc84d041d79880"
  GitExtrasSourceRepository* = "https://github.com/tj/git-extras"
  GitExtrasScratch* = "$out/.git-extras-build"
    ## The copy upstream's install runs in; removed when the install is done.
  GitExtrasMakeArgs* = [
    "PREFIX=$out",
    "SYSCONFDIR=$out/share",
  ]
  GitExtrasNativeBuildDeps* = [
    "sh",
    "make",
    "bash",
    "column",
    "grep",
    "mkdir",
    "cp",
    "rm",
  ]
  GitExtrasRuntimeDeps* = [
    "bash",
    "git",
  ]

proc installCommand(): string =
  ## Upstream's install, run in the scratch copy.
  result = "cd " & GitExtrasScratch & "/src && " &
    "SKIP_CONFLICT_CHECK=yes TMPDIR=" & GitExtrasScratch & "/tmp " &
    "make install"
  for arg in GitExtrasMakeArgs:
    result.add(" " & arg)

package gitExtrasSource:
  versions:
    "7.5.0":
      sourceRevision = GitExtrasVersion
      sourceUrl = GitExtrasSourceUrl
      sourceRepository = GitExtrasSourceRepository

  fetch:
    url: GitExtrasSourceUrl
    sha256: GitExtrasSourceHash
    # A GitHub tag archive wraps its tree in one `git-extras-7.5.0`
    # directory.
    extractStrip: 1

  nativeBuildDeps:
    ## The from-source-custom driver: the `build:` block below is the build.
    "sh"
    "make"
    ## The Makefile sets `SHELL := bash`, and `check_dependencies.sh` and
    ## every installed script are bash scripts.
    "bash"
    ## `check_dependencies.sh` refuses to install without `column`. It is
    ## named as the tool, like `grep` below: the catalog's `util-linux`
    ## identity is that package's libraries, not its commands.
    "column"
    ## The install greps upstream's lists of the commands that work outside
    ## a repository or need a commit. (It also lists the user's git aliases
    ## with `git` and `awk`, but `SKIP_CONFLICT_CHECK=yes` discards them.)
    "grep"
    "mkdir"
    "cp"
    "rm"

  executable `git-extras`:
    build:
      shell "rm -rf " & GitExtrasScratch & " $out/bin $out/share && " &
        "mkdir -p " & GitExtrasScratch & "/tmp"
      shell "cp -a $extracted/. " & GitExtrasScratch & "/src/"
      shell installCommand()
      shell "rm -rf " & GitExtrasScratch
      shell "mkdir -p $out/share/zsh/site-functions " &
        "$out/share/fish/vendor_completions.d && " &
        "cp $extracted/etc/git-extras-completion.zsh " &
        "$out/share/zsh/site-functions/_git_extras && " &
        "cp $extracted/etc/git-extras.fish " &
        "$out/share/fish/vendor_completions.d/git-extras.fish"
      shell "test \"$(bash $out/bin/git-extras --version)\" = " &
        GitExtrasVersion & " || " &
        "{ echo 'git-extras does not report " & GitExtrasVersion & "' >&2; exit 1; }"

  runtimeDeps:
    ## Every script starts with `#!/usr/bin/env bash` and drives git.
    "bash"
    "git"
