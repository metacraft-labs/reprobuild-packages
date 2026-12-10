## tremc, a curses interface to the Transmission BitTorrent daemon, built
## from its upstream release tag.
##
## tremc is one Python 3 script that talks to a local or remote
## `transmission-daemon` over its RPC interface and draws the torrent list,
## details and peers with `curses`. It needs only the standard library.
##
## ## What the version pins
##
## 0.9.6 (2026-03-04), the latest release. Upstream publishes the release as
## the `0.9.6` git tag; the fetch is a `git archive` of the commit that tag
## points to (`4c09c26d`). Its SHA-256 was computed here over that archive,
## made from a clone of upstream, and the engine's git fetch reproduces it.
## The extracted tree has the Nix NAR hash Nixpkgs pins for the same tag
## (`sha256-GbQ1x973M9sP9360gEzCypU7JlxwH/Uo/tUUQRlNfC8=`).
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64, then `tremc --version` and `tremc --help`. A path-mode
## build of a shell recipe downloads `gitUrl` with curl instead of cloning
## it, so the archive above was placed in the recipe's `.repro/fetch/`
## first, as the git fetch writes it; the build's SHA-256 check passed.
##
## ## The install
##
## Nothing is built. The steps are upstream's `make install` with an empty
## `PREFIX`, the form Nixpkgs runs (`DESTDIR=$out`): the script to `bin/`,
## `tremc.1` to `share/man/man1`, the Bash completion to
## `share/bash-completion/completions/tremc` and the Zsh one to
## `share/zsh/site-functions/_tremc`. The script keeps upstream's
## `#!/usr/bin/env python3`, so it runs the python3 the runtime dependency
## puts on PATH (upstream's README names Python 3.2 as the minimum). That
## interpreter must have `curses`, which the catalog's python3 builds
## against ncurses.
##
## ## Optional features
##
## tremc imports three optional modules when they are present: IPy (peer
## addresses), pyperclip (copying magnet links) and geoip2 (peer
## countries). Nixpkgs adds IPy and pyperclip, puts xclip on PATH for
## pyperclip (`x11Support`, on by default off macOS) and adds GeoIP behind
## `useGeoIP` (off by default). None of these modules is in the catalog, so
## this recipe builds the plain script and offers no switch; tremc runs
## without them and leaves those features off.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/tr/tremc` (`buildPythonApplication` without a
## build step, `make install`, the options above). Spack has no tremc
## package. Neither applies a patch.

import repro_project_dsl

const
  TremcVersion* = "0.9.6"
  TremcCommit* = "4c09c26dc1d2e00d4829dad8413b058444e8af1d"
  TremcGitUrl* = "https://github.com/tremc/tremc"
  TremcArchiveSha256* =
    "52508dcb0d5bfa68b30d3ebb552b2ab3ca256dc8055676ccd503510c8bd1b912"
  TremcNativeBuildDeps* = [
    "sh",
    "mkdir",
    "cp",
    "chmod",
  ]
  TremcRuntimeDeps* = [
    "python3",
  ]

package tremcSource:
  versions:
    "0.9.6":
      sourceRevision = TremcVersion
      sourceUrl = TremcGitUrl
      sourceRepository = TremcGitUrl

  fetch:
    gitUrl: TremcGitUrl
    gitRevision: TremcCommit
    sha256: TremcArchiveSha256
    # `git archive` has no top-level directory: the tree lands as is.
    extractStrip: 0

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable tremc:
    build:
      shell "mkdir -p $out/bin $out/share/man/man1 " &
        "$out/share/bash-completion/completions $out/share/zsh/site-functions"
      shell "cp $extracted/tremc $out/bin/tremc && chmod 755 $out/bin/tremc"
      shell "cp $extracted/tremc.1 $out/share/man/man1/tremc.1"
      shell "cp $extracted/completion/bash/tremc.sh " &
        "$out/share/bash-completion/completions/tremc"
      shell "cp $extracted/completion/zsh/_tremc " &
        "$out/share/zsh/site-functions/_tremc"
      shell "chmod 644 $out/share/man/man1/tremc.1 " &
        "$out/share/bash-completion/completions/tremc " &
        "$out/share/zsh/site-functions/_tremc"

  runtimeDeps:
    "python3"
