## `erlang` built from the upstream Erlang/OTP 29.2 release source.
##
## A from-source realization of the `erlang` package that reprobuild's
## standard library defines (`repro_dsl_stdlib/packages/erlang.nim`, with its
## `erl`, `erlc` and `escript` siblings), not a second package. Upstream
## publishes no Linux binary: the OTP release assets are the source tarball,
## the documentation and the Windows installer only.
##
## ## Source and digest
##
## `otp_src_29.2.tar.gz` from the OTP-29.2 GitHub release (2026-12-09). The
## SHA-256 below is the one upstream publishes in the release's `SHA256.txt`,
## and it matches the digest of the bytes downloaded on 2026-12-10. The
## tarball carries a generated `configure` (no autoconf regeneration), the
## prebuilt bootstrap `.beam` files the build starts from, and bundled zlib,
## zstd, PCRE2, asmjit and Ryu.
##
## Not built: a path-mode build needs `ncurses`, `openssl` and `zlib`
## realizations the sandbox did not have. The smoke run is
## `ErlangSmokeCommand`.
##
## ## Prior art
##
## nixpkgs `pkgs/development/interpreters/erlang/generic-builder.nix`
## (29.nix, 29.2) and Spack `repos/spack_repo/builtin/packages/erlang`
## (newest 27.3). The dependency set is nixpkgs': ncurses, OpenSSL and zlib
## linked, Perl to drive the build. Spack links ncurses only and so builds
## without `crypto`, `ssl` and `ssh`, which `rebar3` and `mix` need; this
## recipe follows nixpkgs. nixpkgs' `libxslt`/`libxml2`/`m4` serve its
## documentation build and the shipped `configure`, which this recipe
## needs neither of.
##
## Options mirrored from nixpkgs' builder arguments, same defaults:
##
## * `kernelPoll` (`enableKernelPoll ? true`): `--enable-kernel-poll`.
## * `jit` (no nixpkgs argument; upstream's `--disable-jit`): the x86_64
##   and aarch64 JIT, on by default as upstream.
## * `wxSupport`, `javacSupport`, `odbcSupport`, `systemdSupport`: not
##   offered. Each links a library the catalog does not provide yet
##   (wxWidgets, a JDK, unixODBC, libsystemd), and a dependency list cannot
##   follow a configurable. They are off, as in nixpkgs' `beam_minimal`
##   (wx and systemd) and its defaults (javac and odbc). The wx GUI
##   applications `observer`, `debugger` and `et` are left out with wx.
##
## nixpkgs' `--enable-threads`, `--enable-smp-support` and `--enable-hipe`
## are not passed: OTP 29's `configure` has none of them (threads and SMP
## are always on, HiPE was removed in OTP 24). nixpkgs' rewrite of
## `disksup.erl`'s `"sh "` to an absolute shell is not needed: `sh` is on
## the build and runtime `PATH`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  ErlangVersion* = "29.2"
  ErlangSourceUrl* =
    "https://github.com/erlang/otp/releases/download/OTP-" & ErlangVersion &
    "/otp_src_" & ErlangVersion & ".tar.gz"
  ErlangSourceSha256* =
    "b5d2a40c3503c0f2e930e69eb349b50cdf6a52dbcbc56c7efc8c0942dd27d0b1"

  ErlangKernelPollConfigKey* = "package.erlangSource.kernelPoll"
  ErlangJitConfigKey* = "package.erlangSource.jit"

  ErlangCommands* = [
    "erl", "erlc", "escript", "dialyzer", "typer", "ct_run", "epmd",
    "run_erl", "to_erl",
  ]
    ## What `make install` links into `<prefix>/bin`, each a symlink to
    ## `../lib/erlang/bin/<name>`.

  ErlangSkippedApplications* = [
    "wx", "observer", "debugger", "et", "jinterface", "odbc",
  ]
    ## Passed as `--without-<app>`; see the header for why.

  ErlangSmokeCommand* =
    "erl -noshell -eval 'io:format(\"~s~n\", " &
    "[erlang:system_info(otp_release)]), " &
    "{ok, _} = application:ensure_all_started(crypto), halt().'"
    ## The V2 smoke run: prints `29` and loads the `crypto` NIF, which
    ## fails if OpenSSL was not found or not linked.

  ## `make install` links `<prefix>/bin/erl` and its siblings to
  ## `../lib/erlang/bin/<name>`. The `erl` script finds its root by walking up
  ## from `$0` to the directory holding `erts-<vsn>`, which a call through
  ## `bin/erl` never meets (`bin`'s parents are `usr` and `/`), so it falls
  ## back to the configure-time `/usr/lib/erlang`, where nothing is installed
  ## when this output is placed anywhere else. Each link is replaced with a
  ## short script that execs the real file by its path relative to the
  ## script's own resolved location, so every command works wherever the
  ## tree lands. The second candidate root is the from-source staging
  ## layout: an executable staged at `.repro/output/<name>/<name>` (a
  ## dereferenced copy) beside the install mirror at
  ## `.repro/output/install/usr`.
  ErlangBinWrapperCommand* = """cd "$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin" && for f in *; do [ -L "$f" ] || continue; t=$(readlink "$f"); case "$t" in ../lib/erlang/*) ;; *) continue ;; esac; rel=${t#../}; rm -f "$f"; printf '#!/bin/sh\nhere=$(dirname "$(readlink -f "$0")")\nfor root in "$here/.." "$here/../install/usr"; do\n  [ -x "$root/%s" ] && exec "$root/%s" "$@"\ndone\necho "%s: no lib/erlang beside $0" >&2\nexit 127\n' "$rel" "$rel" "$f" > "$f"; chmod 0755 "$f"; done"""

proc erlangConfigureOptions*(opensslPrefix: string; kernelPoll: bool = true;
                             jit: bool = true): seq[string] =
  ## The `configure` arguments, rendered rather than written inline so the
  ## build and the tests cannot disagree.
  result = @[
    # An explicit prefix makes a missing or unusable OpenSSL a configure
    # error. Without one, configure only warns and silently drops the
    # `crypto`, `ssl` and `ssh` applications.
    "--with-ssl=" & opensslPrefix,
    # The catalog's ncurses is built wide with a separate terminfo library,
    # `libtinfow`, which OTP's probe list (`tinfo ncurses curses termcap
    # termlib`) does not name. `TERMCAP_LIB` is the precious variable that
    # chooses it.
    "TERMCAP_LIB=-ltinfow",
    # Embedded build paths and timestamps out of the `.beam` files.
    "--enable-deterministic-build",
    "--without-javac",
  ]
  for app in ErlangSkippedApplications:
    result.add("--without-" & app)
  result.add(if kernelPoll: "--enable-kernel-poll" else: "--disable-kernel-poll")
  if not jit:
    result.add("--disable-jit")

proc erlangKernelPollRequested*(): bool =
  readConfigurable[bool](ErlangKernelPollConfigKey)

proc erlangJitRequested*(): bool =
  readConfigurable[bool](ErlangJitConfigKey)

package erlangSource:
  versions:
    "29.2":
      sourceRevision = "OTP-" & ErlangVersion
      sourceUrl = ErlangSourceUrl
      sourceRepository = "https://github.com/erlang/otp.git"

  fetch:
    url: ErlangSourceUrl
    sha256: ErlangSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # C for the runtime system, C++17 for the JIT.
    "gcc >=11"
    "make >=4"
    # erts' configure refuses to continue without Perl 5; the emulator's
    # generated sources are Perl scripts' output.
    "perl >=5"
    # Fetch and archive extraction.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # Configure probes, Makefile helpers and the install script.
    "find"
    "sed"
    "grep"
    "awk"
    "cmp"
    "diff"
    "cp"
    "ln"
    "chmod"
    # `ErlangBinWrapperCommand`.
    "readlink"
    "dirname"

  buildDeps:
    # `erl`'s line editing (`TERMCAP_LIB=-ltinfow`).
    "ncurses >=6.0"
    # The `crypto` NIF, and with it `ssl`, `ssh` and `public_key`.
    "openssl >=3.0"
    # The `zlib` module; configure falls back to the bundled copy without it.
    "zlib"

  config:
    ## No prefix lifted from `configureFlags:`; flags rendered by
    ## `erlangConfigureOptions`.
    ##
    ## epoll/kqueue-based I/O polling (nixpkgs `enableKernelPoll`).
    kernelPoll: bool = true
    ## The BEAM JIT on x86_64 and aarch64 (upstream `--disable-jit`).
    jit: bool = true

  executable erl:
    discard

  executable erlc:
    discard

  executable escript:
    discard

  executable dialyzer:
    discard

  executable epmd:
    discard

  build:
    setCurrentOwningPackageOverride("erlangSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        # OTP does not build out of tree: its Makefiles locate everything
        # through `ERL_TOP`, which configure sets to the source directory.
        buildDir = "src",
        configureOptions = erlangConfigureOptions(
          sourcePackageInstallPath("openssl", "usr"),
          kernelPoll = erlangKernelPollRequested(),
          jit = erlangJitRequested()),
        postInstallCommands = @[ErlangBinWrapperCommand],
        extraEnv = @[
          # Unicode file names in the build tree and the compiled stdlib,
          # as nixpkgs and upstream CI set.
          ("LANG", "C.UTF-8"),
        ])
      discard pkg.executable("erl")
      discard pkg.executable("erlc")
      discard pkg.executable("escript")
      discard pkg.executable("dialyzer")
      discard pkg.executable("epmd")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
    "openssl >=3.0"
    "zlib"
