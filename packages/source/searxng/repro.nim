## SearXNG from source: the metasearch engine, as one Python module tree.
##
## SearXNG is pure Python. Its C-extension dependencies (lxml, PyYAML's
## accelerator, ...) and most of its pure-Python ones are distribution
## packages on the hosts it runs on, so they are NOT part of this prefix: a
## consuming system unit binds a `package(apt, ...)` closure of
## `python3 python3-lxml python3-flask python3-flask-babel python3-babel
## python3-httpx python3-h2 python3-socksio python3-python-socks
## python3-async-timeout python3-certifi python3-cloudscraper python3-isodate
## python3-jinja2 python3-markdown-it python3-pygments python3-dateutil
## python3-yaml python3-sniffio python3-typer python3-typing-extensions
## python3-whitenoise` over `/usr` and runs `/usr/bin/python3 -P -m searx.webapp`
## with this prefix's `lib/python3.13/site-packages` on `PYTHONPATH`
## (reprobuild-pm ReproOS-Add-On-Mode.md §8.3). Verified on a Raspberry Pi 2
## (Raspberry Pi OS trixie armhf) against Debian trixie's packages.
## The launcher, `bin/searxng`, runs that interpreter as `python3 -P`, so it
## requires Python 3.11 or newer and exits non-zero on an older one; it finds
## this prefix from its own resolved path (see `SearxngLauncherLines`).
##
## What this prefix holds is what those distributions lack: the `searx`
## package itself (no distribution packages SearXNG), and the three
## `requirements.txt` entries that are not in Debian trixie — `httpx-socks`,
## `valkey` and `msgspec` — copied in from their own recipes. msgspec is a C
## extension for which only an armv7l build is realized
## (`packages/source/python-msgspec` says why), so the assembled prefix is
## for CPython 3.13 on armv7l hosts; the directory name records the
## interpreter.
##
## ## What the version pins
##
## Upstream has no releases. The commit is the one infra's nixpkgs
## resolves for high-mem-server (`pkgs.searxng.src.rev` = `dce3bb69`,
## 2026-05-16, measured at infra `b468867f`; its running unit's store path
## is `searxng-0-unstable-2026-05-16`), so the add-on host runs the same
## code as the NixOS host it takes the service over from. The build writes `searx/version_frozen.py` with the strings
## nixpkgs writes, because `searx.version` otherwise shells out to `git` at
## import time and this is a tarball. Bump the commit, the date and the
## tarball hash together.

import std/[sequtils, strutils]

import repro_project_dsl

import ../python_module_root_guard

const
  SearxngCommit = "dce3bb69bb45519bde01c610e09e45cd42fd896c"
  SearxngDate = "2026.05.16"
  SearxngSourceUrl =
    "https://github.com/searxng/searxng/archive/" & SearxngCommit & ".tar.gz"
  SearxngSourceSha256 =
    "bdf08984b48d9e6fd7e3eecf8a272aad7bd4ba911cee34e39b677c0ea1595154"
  SitePackages = "lib/python3.13/site-packages"
  SearxngLauncherLines* = [
    ## The lines of `bin/searxng`; none holds a single quote, as the install
    ## action quotes each with them. The launcher resolves its own path with
    ## `readlink -f`, through any symbolic links, and uses the prefix above
    ## the `bin` directory it is installed in. It exits with status 127 when
    ## it was started by a name without a `/`, when it does not resolve to a
    ## file named `bin/searxng`, when the prefix is not an absolute path
    ## free of `:`, or when it holds no `searx`. `PYTHONPATH` is the prefix's
    ## site-packages followed by the caller's non-empty entries. The
    ## launcher runs `python3 -P -m`, so it requires Python 3.11 or newer
    ## (the add-on host's is CPython 3.13); an older interpreter rejects
    ## `-P` and the launcher exits non-zero.
    "#!/bin/sh",
    "case $0 in */*) ;; *) exit 127 ;; esac",
    "SEARXNG_SELF=$(readlink -f -- \"$0\") || exit 127",
    "[ -f \"$SEARXNG_SELF\" ] || exit 127",
    "case $SEARXNG_SELF in */bin/searxng) ;; *) exit 127 ;; esac",
    "PREFIX=${SEARXNG_SELF%/bin/searxng}",
    "case $PREFIX in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
    "[ -d \"$PREFIX/" & SitePackages & "/searx\" ] || exit 127",
    "[ \"$PREFIX/bin/searxng\" -ef \"$SEARXNG_SELF\" ] || exit 127",
    "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
      "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)",
    "SEARXNG_PYTHONPATH=$PREFIX/" & SitePackages & "$CALLER_PYTHONPATH",
    "case $SEARXNG_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac",
    "PYTHONPATH=\"$SEARXNG_PYTHONPATH\" exec /usr/bin/python3 -P -m searx.webapp \"$@\"",
  ]
  SearxngModuleDeps* = ["python-msgspec", "python-httpx-socks", "python-valkey"]
    ## The commands whose module roots are copied into the prefix.

package searxngSource:
  versions:
    "2026.05.16":
      sourceRevision = SearxngCommit
      sourceUrl = SearxngSourceUrl
      sourceRepository = "https://github.com/searxng/searxng"

  fetch:
    url: SearxngSourceUrl
    sha256: SearxngSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # The three requirements no distribution supplies, each a catalog
    # package whose command prints its module root.
    "python-msgspec"
    "python-httpx-socks"
    "python-valkey"
    # Resolves each command to the prefix it is installed in, to check the
    # root it prints (python_module_root_guard.nim).
    "readlink"

  executable searxng:
    build:
      shell "mkdir -p \"$out/bin\" \"$out/" & SitePackages & "\""
      shell "cp -a \"$extracted/searx\" \"$out/" & SitePackages & "/\""
      shell "printf '%s\\n' " &
        "'VERSION_STRING=\"" & SearxngDate & "+" & SearxngCommit[0 .. 7] & "\"' " &
        "'VERSION_TAG=\"" & SearxngDate & "+" & SearxngCommit[0 .. 7] & "\"' " &
        "'DOCKER_TAG=\"" & SearxngDate & "-" & SearxngCommit[0 .. 7] & "\"' " &
        "'GIT_URL=\"https://github.com/searxng/searxng\"' " &
        "'GIT_BRANCH=\"master\"' " &
        "> \"$out/" & SitePackages & "/searx/version_frozen.py\""
      # Each root is copied only once it is matched to the dependency's own
      # installed tree (python_module_root_guard.nim).
      shell pythonModuleRootCopy("python-msgspec", ".",
          "$out/" & SitePackages, "searxng") & "; " &
        pythonModuleRootCopy("python-httpx-socks", ".",
          "$out/" & SitePackages, "searxng") & "; " &
        pythonModuleRootCopy("python-valkey", ".",
          "$out/" & SitePackages, "searxng")
      shell "test -f \"$out/" & SitePackages & "/msgspec/_core.cpython-313-arm-linux-gnueabihf.so\""
      # The launcher runs the host's interpreter (inside an add-on unit that
      # is the bound closure's /usr/bin/python3) with this tree first on the
      # path. Arguments pass through to `searx.webapp`. See
      # `SearxngLauncherLines` for how it finds the tree.
      shell "printf '%s\\n' " &
        SearxngLauncherLines.mapIt("'" & it & "'").join(" ") &
        " > \"$out/bin/searxng\""
      shell "chmod +x \"$out/bin/searxng\""

  runtimeDeps:
    # The runtime is the HOST's: CPython 3.13 and the C-extension packages
    # listed in the header come from the consuming unit's `package(apt)`
    # closure (Debian trixie), not from this catalog, and the prefix is
    # for CPython 3.13 on armv7l only (msgspec's `.so`). Nothing here can
    # name that closure, so the requirement is stated in the header and
    # enforced by the unit that binds the closure (ReproOS-Add-On-Mode §8.3).
    # The launcher also runs `readlink`.
    "readlink"
