## liquidprompt -- the adaptive prompt for bash and zsh, installed from
## upstream's release tarball. It is shell code that the shell sources, so
## nothing is compiled.
##
## Version 2.3.0. The source is `liquidprompt-v2.3.0.tar.gz`, the tarball
## upstream's release workflow attaches to the release. Unlike the git tag,
## it carries the generated `liquidpromptrc-dist` and the man pages, so
## installing needs neither Sphinx nor upstream's doc tools. Upstream
## publishes no checksum file: the SHA-256 below was computed over the
## downloaded tarball (2026-12-10) and matches GitHub's digest for the
## asset.
##
## Build status: built in the cloud sandbox (V2).
##
## The 2.3.0 script still sets `_LP_VERSION=(2 3 0 rc.1)`, so it reports
## itself as `2.3.0-rc.1`. Upstream did not bump it for the final release,
## and this recipe does not patch it.
##
## Prior art: nixpkgs `pkgs/by-name/li/liquidprompt/package.nix` (no
## patches, no override arguments; it still packages 2.2.1). Spack does not
## package it. The layout follows nixpkgs' install phase:
##
## * `bin/liquidprompt`, so that `source liquidprompt` finds it on PATH.
##   Upstream's own mode (0755) is kept; executing it only prints that it
##   must be sourced.
## * `share/zsh/plugins/liquidprompt/` holds the zsh plugin file and the
##   script it sources from its own directory.
## * `share/liquidprompt/themes` and `share/liquidprompt/contrib/presets`.
## * `share/doc/liquidprompt/liquidpromptrc-dist`. nixpkgs generates this
##   with `tools/config-from-doc.sh`; here it is upstream's generated copy
##   from the tarball.
##
## There is one addition: the man pages the tarball ships, under
## `share/man`.

import repro_project_dsl

const
  LiquidpromptVersion* = "2.3.0"
  LiquidpromptSourceUrl* =
    "https://github.com/liquidprompt/liquidprompt/releases/download/v" &
      LiquidpromptVersion & "/liquidprompt-v" & LiquidpromptVersion &
      ".tar.gz"
  LiquidpromptSourceHash* =
    "ff274d36f47f4fb6a34c6eb1eae2d58e51944a863b74031ff29c6c03ab011ec3"
  LiquidpromptSourceRepository* =
    "https://github.com/liquidprompt/liquidprompt"

package liquidpromptSource:
  versions:
    "2.3.0":
      sourceRevision = "v2.3.0"
      sourceUrl = LiquidpromptSourceUrl
      sourceRepository = LiquidpromptSourceRepository

  fetch:
    url: LiquidpromptSourceUrl
    sha256: LiquidpromptSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable liquidprompt:
    build:
      shell "rm -rf $out/bin $out/share && " &
        "mkdir -p $out/bin $out/share/zsh/plugins/liquidprompt " &
        "$out/share/liquidprompt/contrib $out/share/doc/liquidprompt " &
        "$out/share/man/man3 $out/share/man/man5 $out/share/man/man7"
      shell "cp $extracted/liquidprompt $out/bin/liquidprompt && " &
        "chmod 0755 $out/bin/liquidprompt"
      shell "cp $extracted/liquidprompt $extracted/liquidprompt.plugin.zsh " &
        "$out/share/zsh/plugins/liquidprompt/"
      shell "cp -R $extracted/themes $out/share/liquidprompt/themes"
      shell "cp -R $extracted/contrib/presets " &
        "$out/share/liquidprompt/contrib/presets"
      shell "cp $extracted/liquidpromptrc-dist $out/share/doc/liquidprompt/"
      shell "cp $extracted/docs/_build/man/liquidprompt.3 $out/share/man/man3/ && " &
        "cp $extracted/docs/_build/man/liquidprompt.5 $out/share/man/man5/ && " &
        "cp $extracted/docs/_build/man/liquidprompt.7 $out/share/man/man7/"
