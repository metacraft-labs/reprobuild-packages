## autojump -- a `cd` that learns: it keeps a weighted database of the
## directories visited and jumps to the best match for a pattern. A Python 3
## program plus the shell functions that feed it.
##
## Version 22.5.3, upstream tag `release-v22.5.3` (commit 06e082c9). Upstream
## publishes no release archives, no checksum files and no PyPI
## distribution. The source is therefore the `git archive` of the tagged
## commit, fetched from upstream's git repository. The SHA-256 below was
## computed over that archive, built from bytes fetched here (2026-12-10).
## Two separate fetches and an archive of a full clone gave the same digest.
## The tree matches the hash nixpkgs pins for the same tag.
##
## Build status: built in the cloud sandbox (V2). The archive above was
## placed in the fetch cache first, so that build checked its digest but
## did not run the git fetch itself.
##
## Prior art: nixpkgs `pkgs/by-name/au/autojump/package.nix` (python3, no
## patches, no override arguments) and Spack, which does not package it.
## The install runs upstream's `install.py` as nixpkgs does: `--destdir
## $out --prefix ''`, the zsh completion in `share/zsh/site-functions`, and
## nixpkgs' extra copies of the three shell scripts for bash-completion,
## fish's `vendor_conf.d` and zsh. The recipe differs from nixpkgs in three
## places:
##
## * `--force` skips install.py's check that `$SHELL` is bash, zsh, fish or
##   tcsh, which describes the build machine, not the user (Void does the
##   same).
## * The 22.5.3 scripts start with `#!/usr/bin/env python`, a name the
##   catalog does not provide. They are rewritten to `python3`, the change
##   upstream made after the release (commit 96ae111). nixpkgs gets the same
##   effect from its automatic shebang patching.
## * `etc/profile.d/autojump.sh` is not installed. install.py appends the
##   absolute build directory to it whenever the destination is not its
##   default (Void strips that path with sed and Fedora patches install.py),
##   and the catalog's install tree carries only `bin`, `lib`, `include`
##   and `share`. A shell enables autojump by sourcing
##   `share/autojump/autojump.<shell>`; fish loads it by itself from
##   `vendor_conf.d`.
##
## install.py imports its vendored argparse from `./bin` and runs from the
## source root, so it runs on a copy of the source.

import repro_project_dsl

const
  AutojumpVersion* = "22.5.3"
  AutojumpTag* = "release-v22.5.3"
  AutojumpGitUrl* = "https://github.com/wting/autojump.git"
  AutojumpCommit* = "06e082c91805cb022900819b2e0881eeae780d58"
    ## The commit the annotated tag `release-v22.5.3` points at.
  AutojumpArchiveSha256* =
    "148bae936cdb4ec81d6d9a8909d2cc84f6f0a60ea6edb9b2fbbeb7bc9f9ae8b4"
  AutojumpSourceRepository* = "https://github.com/wting/autojump"
  AutojumpPythonFiles* = "autojump autojump_argparse.py autojump_data.py " &
    "autojump_match.py autojump_utils.py"
    ## What install.py puts in `bin/`: the program and the modules it
    ## imports from its own directory.

package autojumpSource:
  versions:
    "22.5.3":
      sourceRevision = AutojumpTag
      sourceUrl = AutojumpGitUrl
      sourceRepository = AutojumpSourceRepository

  fetch:
    gitUrl: AutojumpGitUrl
    gitRevision: AutojumpCommit
    sha256: AutojumpArchiveSha256
    # `git archive` has no top-level directory.
    extractStrip: 0

  nativeBuildDeps:
    "python3 >=3.9"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "sed"

  executable autojump:
    build:
      shell "rm -rf $out/.autojump-build $out/bin $out/share $out/etc && " &
        "mkdir -p $out/.autojump-build"
      shell "cp -a $extracted/. $out/.autojump-build/src/"
      shell "cd $out/.autojump-build/src && PYTHONDONTWRITEBYTECODE=1 " &
        "python3 install.py --force --destdir $out --prefix '' " &
        "--zshshare share/zsh/site-functions"
      shell "rm -rf $out/etc $out/.autojump-build"
      shell "cd $out/bin && sed -i " &
        "'1s|^#!/usr/bin/env python$|#!/usr/bin/env python3|' " &
        AutojumpPythonFiles
      shell "mkdir -p $out/share/bash-completion/completions " &
        "$out/share/fish/vendor_conf.d && " &
        "cp $out/share/autojump/autojump.bash " &
        "$out/share/bash-completion/completions/ && " &
        "cp $out/share/autojump/autojump.fish $out/share/fish/vendor_conf.d/ && " &
        "cp $out/share/autojump/autojump.zsh $out/share/zsh/site-functions/"

  runtimeDeps:
    "python3 >=3.9"
