## The `erlang` from-source recipe.
##
## What these cases guard: the pinned OTP release and its upstream digest,
## the libraries the runtime links (OpenSSL above all, without which
## `configure` silently drops `crypto`, `ssl` and `ssh`), the GUI and Java
## parts that stay out, and the `bin/` wrappers that keep the installed
## tree relocatable.

import std/[os, osproc, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "erlangSource dependency contract":
  test "pins the upstream OTP 29.2 release source":
    let versions = registeredVersions("erlangSource")
    check versions.len == 1
    check versions[0].version == ErlangVersion
    check versions[0].sourceRevision == "OTP-29.2"
    check versions[0].sourceUrl == ErlangSourceUrl
    check versions[0].sourceRepository == "https://github.com/erlang/otp.git"

    let fetch = registeredFetchSpec("erlangSource")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://github.com/erlang/otp/releases/download/OTP-29.2/otp_src_29.2.tar.gz"
    check fetch.hashAlg == dshaSha256
    # Upstream's `SHA256.txt` for the OTP-29.2 release.
    check fetch.hashHex ==
      "b5d2a40c3503c0f2e930e69eb349b50cdf6a52dbcbc56c7efc8c0942dd27d0b1"
    check fetch.extractStrip == 1

  test "exports the OTP commands":
    let names = registeredArtifacts("erlangSource").mapIt(it.artifactName)
    for name in ["erl", "erlc", "escript", "dialyzer", "epmd"]:
      check name in names
    for artifact in registeredArtifacts("erlangSource"):
      check artifact.kind == dakExecutable

  test "links ncurses, OpenSSL and zlib, and builds with Perl":
    let buildDeps = registeredBuildDeps("erlangSource")
    for lib in ["ncurses", "openssl", "zlib"]:
      check buildDeps.anyIt(it.startsWith(lib))
    let runtimeDeps = registeredRuntimeDeps("erlangSource")
    for lib in ["ncurses", "openssl", "zlib"]:
      check runtimeDeps.anyIt(it.startsWith(lib))
    let nativeDeps = registeredNativeBuildDeps("erlangSource")
    for tool in ["gcc", "make", "perl", "sh", "curl", "sha256sum", "tar",
                 "gzip", "sed", "readlink", "dirname"]:
      check nativeDeps.anyIt(it.startsWith(tool))

  test "needs no autotools regeneration and no GUI or Java toolchain":
    # The release tarball carries a generated `configure`; an autoconf here
    # would mean the recipe moved to the git tag.
    let deps = registeredNativeBuildDeps("erlangSource") &
      registeredBuildDeps("erlangSource") &
      registeredRuntimeDeps("erlangSource")
    for absent in ["autoconf", "automake", "libtool", "wxwidgets", "jdk",
                   "openjdk", "unixodbc", "systemd"]:
      check not deps.anyIt(it.startsWith(absent))

suite "erlangSource configure options":
  test "names OpenSSL explicitly and selects the catalog's terminfo library":
    let opts = erlangConfigureOptions("/x/openssl/usr")
    check "--with-ssl=/x/openssl/usr" in opts
    check "TERMCAP_LIB=-ltinfow" in opts
    check "--enable-deterministic-build" in opts
    check "--without-javac" in opts
    for app in ["wx", "observer", "debugger", "et", "jinterface", "odbc"]:
      check ("--without-" & app) in opts
    check not opts.anyIt(it.startsWith("--without-ssl"))
    check not opts.anyIt(it.startsWith("--without-termcap"))

  test "defaults match nixpkgs and upstream":
    # nixpkgs `enableKernelPoll ? true`; the JIT is upstream's default.
    check erlangKernelPollRequested()
    check erlangJitRequested()
    let opts = erlangConfigureOptions("/p")
    check "--enable-kernel-poll" in opts
    check not opts.anyIt(it == "--disable-jit")

  test "the options turn their features off":
    let opts = erlangConfigureOptions("/p", kernelPoll = false, jit = false)
    check "--disable-kernel-poll" in opts
    check "--enable-kernel-poll" notin opts
    check "--disable-jit" in opts

  test "passes none of the nixpkgs flags OTP 29 dropped":
    # OTP 29's configure has no --enable-threads, --enable-smp-support or
    # --enable-hipe; passing them would be noise.
    let opts = erlangConfigureOptions("/p")
    for legacy in ["--enable-threads", "--enable-smp-support",
                   "--enable-hipe"]:
      check legacy notin opts

suite "erlangSource bin wrappers":
  test "replace the install's links with relocatable scripts":
    let root = getTempDir() / "erlang-wrapper-probe"
    removeDir(root)
    let usr = root / "out" / "usr"
    createDir(usr / "bin")
    createDir(usr / "lib" / "erlang" / "bin")
    let real = usr / "lib" / "erlang" / "bin" / "erl"
    writeFile(real, "#!/bin/sh\necho real \"$@\"\n")
    setFilePermissions(real, {fpUserRead, fpUserWrite, fpUserExec})
    createSymlink("../lib/erlang/bin/erl", usr / "bin" / "erl")
    createSymlink("/bin/true", usr / "bin" / "unrelated")
    defer: removeDir(root)

    let wrap = execCmdEx("REPRO_AUTOTOOLS_INSTALL_ROOT=" &
      quoteShell(root / "out") & " sh -c " &
      quoteShell(ErlangBinWrapperCommand))
    check wrap.exitCode == 0
    check not symlinkExists(usr / "bin" / "erl")
    check symlinkExists(usr / "bin" / "unrelated")

    let direct = execCmdEx(quoteShell(usr / "bin" / "erl") & " a b")
    check direct.exitCode == 0
    check direct.output.strip == "real a b"

    # The staged copy of an executable sits at `.repro/output/<name>/<name>`
    # beside the install mirror at `.repro/output/install/usr`.
    let staged = root / "stage"
    createDir(staged / "erl")
    moveDir(root / "out", staged / "install")
    copyFile(staged / "install" / "usr" / "bin" / "erl", staged / "erl" / "erl")
    setFilePermissions(staged / "erl" / "erl",
                       {fpUserRead, fpUserWrite, fpUserExec})
    let viaStage = execCmdEx(quoteShell(staged / "erl" / "erl") & " c")
    check viaStage.exitCode == 0
    check viaStage.output.strip == "real c"
