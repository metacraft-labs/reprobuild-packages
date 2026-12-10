## ddgr, DuckDuckGo from the terminal, built from its upstream release tag.
##
## ddgr is one Python 3 script that uses only the standard library: it
## queries DuckDuckGo's HTML endpoint and prints the results, with an
## interactive prompt for paging and opening them.
##
## ## What the version pins
##
## 2.2 (2023-12-29), the latest release. Upstream publishes the release as
## the `v2.2` git tag; the fetch is a `git archive` of the commit that tag
## points to (`dd78453b`). Its SHA-256 was computed here over that archive,
## made from a clone of upstream, and the engine's git fetch reproduces it.
## Two published records tie the archive to the release: the extracted
## tree has the Nix NAR hash Nixpkgs pins for the `v2.2` tag
## (`sha256-88cCQm3eViy0OwSyCTlnW7uuiFwz2/6Wz45QzxCgXxg=`), and its `ddgr`
## script is byte-identical to the `ddgr.py` of upstream's PyPI sdist
## `ddgr-2.2.tar.gz`, whose SHA-256 PyPI publishes
## (`f58a5eea5e0916a2594eab7d5a8f97c21cbfcb9347dccb60570ccb9cb2c7cbb8`).
## The tag rather than that sdist is fetched because only the tag carries
## the man page and the shell completions.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64, then `ddgr --help` and `ddgr --version`. A path-mode
## build of a shell recipe downloads `gitUrl` with curl instead of cloning
## it, so the archive above was placed in the recipe's `.repro/fetch/`
## first, as the git fetch writes it; the build's SHA-256 check passed.
##
## ## The install
##
## Nothing is built. The steps are upstream's `make install` (the script to
## `bin/`, `ddgr.1` to `share/man/man1`, `README.md` to `share/doc/ddgr`)
## plus the Bash, Fish and Zsh completions Nixpkgs installs, each at the
## path `repro home apply` and the shells look for:
## `share/bash-completion/completions/ddgr`,
## `share/fish/vendor_completions.d/ddgr.fish` and
## `share/zsh/site-functions/_ddgr`. Two deliberate differences: the man
## page stays uncompressed (upstream's Makefile gzips it), and the Bash file
## is named after the command rather than Nixpkgs' `ddgr.bash`. The script
## keeps upstream's `#!/usr/bin/env python3`, so it runs the python3 the
## runtime dependency puts on PATH; upstream requires Python 3.8 or newer.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/dd/ddgr` builds the same tag with `make install
## PREFIX=$out` and `installShellCompletion`. Spack has no ddgr package.
## Neither applies a patch or exposes a configuration option, so this
## recipe has none.

import repro_project_dsl

const
  DdgrVersion* = "2.2"
  DdgrTag* = "v2.2"
  DdgrCommit* = "dd78453b54134feafa9b58eadb3a7f569930ee37"
  DdgrGitUrl* = "https://github.com/jarun/ddgr"
  DdgrArchiveSha256* =
    "490b9110baa138ed39f95014a01989d92f4e4cb84da705c945e11d1988a84e0b"
  DdgrNativeBuildDeps* = [
    "sh",
    "mkdir",
    "cp",
    "chmod",
  ]
  DdgrRuntimeDeps* = [
    "python3 >=3.8",
  ]

package ddgrSource:
  versions:
    "2.2":
      sourceRevision = DdgrTag
      sourceUrl = DdgrGitUrl
      sourceRepository = DdgrGitUrl

  fetch:
    gitUrl: DdgrGitUrl
    gitRevision: DdgrCommit
    sha256: DdgrArchiveSha256
    # `git archive` has no top-level directory: the tree lands as is.
    extractStrip: 0

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable ddgr:
    build:
      shell "mkdir -p $out/bin $out/share/man/man1 $out/share/doc/ddgr " &
        "$out/share/bash-completion/completions " &
        "$out/share/fish/vendor_completions.d $out/share/zsh/site-functions"
      shell "cp $extracted/ddgr $out/bin/ddgr && chmod 755 $out/bin/ddgr"
      shell "cp $extracted/ddgr.1 $out/share/man/man1/ddgr.1"
      shell "cp $extracted/README.md $out/share/doc/ddgr/README.md"
      shell "cp $extracted/auto-completion/bash/ddgr-completion.bash " &
        "$out/share/bash-completion/completions/ddgr"
      shell "cp $extracted/auto-completion/fish/ddgr.fish " &
        "$out/share/fish/vendor_completions.d/ddgr.fish"
      shell "cp $extracted/auto-completion/zsh/_ddgr " &
        "$out/share/zsh/site-functions/_ddgr"
      shell "chmod 644 $out/share/man/man1/ddgr.1 $out/share/doc/ddgr/README.md " &
        "$out/share/bash-completion/completions/ddgr " &
        "$out/share/fish/vendor_completions.d/ddgr.fish " &
        "$out/share/zsh/site-functions/_ddgr"

  runtimeDeps:
    "python3 >=3.8"
