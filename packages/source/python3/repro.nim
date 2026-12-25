## CPython runtime built from the official source release.
##
## ReproOS ships Python entry points from systemd, Plasma, libinput,
## iproute2, and other source-built packages. Keeping Python itself in
## the source suite prevents those runtime tools from depending on a
## bootstrap interpreter.

import std/[os, strutils]

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  Python3RequiredModules* = [
    # Extension modules this build must produce. CPython treats every one of
    # them as optional: when configure does not find a library's headers, or
    # the module fails to compile or to import, the build still succeeds and
    # the interpreter silently lacks the module. Each one is listed because
    # the recipe provides what it needs through `buildDeps:` (zlib, xz,
    # ncurses, libffi, expat, openssl, sqlite, readline) or because CPython
    # builds it from its own bundled sources (`_decimal` with libmpdec,
    # `_blake2`).
    # Every one is a shared module in `lib-dynload` in this configuration.
    #
    # Not listed, on purpose: `_bz2`, `_dbm`, `_gdbm` and `_tkinter` are
    # marked not available below because their libraries are not part of the
    # runtime closure, and `_uuid` because libuuid is not a build dependency;
    # `nis` and `_crypt` no longer exist in CPython 3.13, which removed them
    # (PEP 594).
    "zlib", "_lzma", "_curses", "_curses_panel", "_ctypes", "pyexpat",
    "_elementtree", "_ssl", "_hashlib", "_sqlite3", "readline", "_decimal",
    "_blake2"]

  Python3RequiredModulesCheck* =
    # Fails the build when a required module is absent from the staged
    # install's `lib-dynload`. CPython renames a module that built but failed
    # to import to `<name>.<suffix>_failed.so`, so that spelling counts as
    # absent. The whole check is one compound command whose last command
    # is the verdict, so it fails the `set -e` script it runs in.
    "set -- \"$REPRO_AUTOTOOLS_INSTALL_ROOT\"/usr/lib/python3.*/lib-dynload; " &
    "if [ \"$#\" -ne 1 ] || [ ! -d \"$1\" ]; then " &
    "echo \"python3: expected one lib-dynload directory under " &
    "$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/lib\" >&2; exit 1; fi; " &
    "dynload=$1; missing=; " &
    "for module in " & Python3RequiredModules.join(" ") & "; do " &
    "found=; " &
    "for candidate in \"$dynload/$module\".cpython-*.so; do " &
    "case $candidate in *_failed.so) ;; *) " &
    "if [ -f \"$candidate\" ]; then found=1; fi;; esac; done; " &
    "if [ -z \"$found\" ]; then missing=\"$missing $module\"; fi; done; " &
    "if [ -n \"$missing\" ]; then " &
    "echo \"python3: required extension modules were not built:$missing\" >&2; " &
    "exit 1; fi"

proc expatRecipeVersion(recipe: string): string =
  # The release the catalog's expat source recipe builds: the `versions:`
  # entry whose `sourceUrl` is the archive its `fetch:` block downloads.
  # Matching the fetched archive, rather than taking an entry by position,
  # holds however many versions the block lists.
  proc quoted(line: string): string =
    let first = line.find('"')
    let last = line.rfind('"')
    if first >= 0 and last > first: line[first + 1 ..< last] else: ""
  var fetchUrl = ""
  var inFetch = false
  for line in recipe.splitLines():
    if line.startsWith("  fetch:"):
      inFetch = true
    elif inFetch and line.strip().startsWith("url:"):
      fetchUrl = quoted(line)
      break
  doAssert fetchUrl.len > 0, "packages/source/expat/repro.nim: no fetch url"
  var inVersions = false
  var current = ""
  var matches: seq[string] = @[]
  for line in recipe.splitLines():
    if line.startsWith("  versions:"):
      inVersions = true
    elif inVersions and line.len > 0 and not line.startsWith(" "):
      break
    elif inVersions and line.startsWith("  ") and not line.startsWith("   ") and
        not line.strip().startsWith("#"):
      break
    elif inVersions and line.startsWith("    \"") and line.strip().endsWith("\":"):
      current = quoted(line)
    elif inVersions and current.len > 0 and
        line.strip().startsWith("sourceUrl") and quoted(line) == fetchUrl:
      if current notin matches:
        matches.add(current)
  doAssert matches.len == 1, "packages/source/expat/repro.nim: expected " &
    "one versions: entry whose sourceUrl is the fetched archive, found " &
    $matches
  matches[0]

const
  ExpatRecipeVersion* = expatRecipeVersion(staticRead("../expat/repro.nim"))
    # Read from the expat recipe rather than written here, so the check below
    # follows that recipe when its version changes.

  Python3LibraryReportScript* =
    # Run by the staged interpreter with the staged install root, the expat
    # recipe's install directory, its own memory map, the libffi recipe's
    # install directory and the Nix store as arguments. Reports the expat
    # version pyexpat sees, the install directories of the two recipes and
    # every libexpat and libffi the process loaded (all resolved through
    # symlinks; a map path is the sixth field, kept whole when it holds
    # spaces, with a trailing " (deleted)" dropped), and every Nix-store path
    # embedded in the interpreter, libpython or pyexpat (an RPATH/RUNPATH)
    # that is an expat package by its name or holds a libexpat, whatever the
    # package is called.
    "import _ctypes, glob, os, pyexpat, re, sys\n" &
    "print(pyexpat.EXPAT_VERSION)\n" &
    "print(\"expected \" + os.path.realpath(sys.argv[2]))\n" &
    "print(\"libffi-expected \" + os.path.realpath(sys.argv[4]))\n" &
    "loaded = set()\n" &
    "libffi = set()\n" &
    "for raw in open(sys.argv[3], \"rb\"):\n" &
    "    fields = raw.decode(\"utf-8\", \"surrogateescape\").rstrip(\"\\n\").split(None, 5)\n" &
    "    if len(fields) < 6:\n" &
    "        continue\n" &
    "    path = fields[5]\n" &
    "    if path.endswith(\" (deleted)\"):\n" &
    "        path = path[:-len(\" (deleted)\")]\n" &
    "    if os.path.basename(path).startswith(\"libexpat\"):\n" &
    "        loaded.add(os.path.realpath(path))\n" &
    "    if os.path.basename(path).startswith(\"libffi\"):\n" &
    "        libffi.add(os.path.realpath(path))\n" &
    "for path in sorted(loaded):\n" &
    "    print(\"loaded \" + path)\n" &
    "for path in sorted(libffi):\n" &
    "    print(\"libffi-loaded \" + path)\n" &
    "store = os.fsencode(sys.argv[5])\n" &
    "pattern = re.compile(re.escape(store) + rb\"/[0-9a-z]{32}-[^\\x00:\\s]*\")\n" &
    "def is_expat(path):\n" &
    "    package = path[len(store) + 34:]\n" &
    "    names = [os.path.basename(path)] + (os.listdir(path) if os.path.isdir(path) else [])\n" &
    "    return package.startswith(b\"expat-\") or any(name.startswith(b\"libexpat\") for name in names)\n" &
    "paths = [p for p in [sys.executable, getattr(pyexpat, \"__file__\", None)] if p] + glob.glob(sys.argv[1] + \"/usr/lib/libpython3*.so*\")\n" &
    "for path in paths:\n" &
    "    for found in sorted(set(pattern.findall(open(path, \"rb\").read()))):\n" &
    "        if is_expat(found):\n" &
    "            print(\"embedded \" + path + \" \" + os.fsdecode(found))\n"

proc python3LibraryCheck*(expatInstallRoot, libffiInstallRoot: string): string =
  ## pyexpat must use the catalog's expat source build (`--with-system-expat`
  ## with expat routed to its source recipe by `repro-tool-provisioning.toml`
  ## beside this recipe), not CPython's bundled copy and not a Nix-provided
  ## expat. CPython 3.13's configure links `-lexpat` from the compiler's
  ## library search path, which the engine builds from the declared
  ## dependencies, and gives the action the same directories on
  ## LD_LIBRARY_PATH; the staged interpreter imports pyexpat with that
  ## inherited path behind the staged libpython. The build fails unless
  ## pyexpat reports the expat recipe's version, every libexpat the process
  ## loaded lies under `expatInstallRoot` (the expat recipe's install
  ## directory, `sourcePackageInstallRoot("expat")`, compared after both are
  ## resolved through symlinks), at least one was loaded, none comes from the
  ## Nix store, and no Nix-store path holding an expat is embedded in the
  ## interpreter, libpython or pyexpat.
  ##
  ## `_ctypes` must likewise use the libffi recipe's build: every libffi the
  ## process loaded lies under `libffiInstallRoot` and at least one was
  ## loaded. The engine reads the provisioning file only when this directory
  ## is the project being built, so when python3 is another project's
  ## dependency this check is what refuses a substitute. The verdict is the
  ## last command, so it fails the `set -e` script it runs in.
  "root=$REPRO_AUTOTOOLS_INSTALL_ROOT; " &
    "facts=$(PYTHONPATH= PYTHONHOME=\"$root/usr\" " &
    "LD_LIBRARY_PATH=\"$root/usr/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}\" " &
    "\"$root/usr/bin/python3\" -B -S -c '" & Python3LibraryReportScript &
    "' \"$root\" " & quoteShell(expatInstallRoot) & " /proc/self/maps " &
    quoteShell(libffiInstallRoot) & " /nix/store) || " &
    "{ echo \"python3: the staged interpreter could not import pyexpat and _ctypes\" >&2; exit 1; }; " &
    "version=${facts%%\"\n\"*}; " &
    "if [ \"$version\" != \"expat_" & ExpatRecipeVersion & "\" ]; then " &
    "echo \"python3: pyexpat reports $version, the expat recipe builds " &
    ExpatRecipeVersion & "\" >&2; exit 1; fi; " &
    "set -f; IFS='\n'; expected=; loaded=; ffiexpected=; ffiloaded=; " &
    "for line in $facts; do case $line in \"expected \"*) expected=${line#expected };; " &
    "\"libffi-expected \"*) ffiexpected=${line#libffi-expected };; esac; done; " &
    "if [ -z \"$expected\" ]; then echo \"python3: the staged interpreter did not report the expat recipe's install directory\" >&2; exit 1; fi; " &
    "for line in $facts; do case $line in " &
    "\"loaded /nix/store/\"*) echo \"python3: a Nix-provided libexpat is in python3's closure: ${line#loaded }\" >&2; exit 1;; " &
    "\"loaded $expected/\"*) loaded=1;; " &
    "\"loaded \"*) echo \"python3: pyexpat loaded a libexpat outside the expat recipe's install directory $expected: ${line#loaded }\" >&2; exit 1;; " &
    "\"embedded \"*) echo \"python3: a Nix-provided expat is in python3's closure: ${line#embedded }\" >&2; exit 1;; " &
    "\"libffi-loaded $ffiexpected/\"*) ffiloaded=1;; " &
    "\"libffi-loaded \"*) echo \"python3: _ctypes loaded a libffi outside the libffi recipe's install directory $ffiexpected: ${line#libffi-loaded }\" >&2; exit 1;; " &
    "esac; done; " &
    "if [ -z \"$loaded\" ]; then echo \"python3: pyexpat loaded no libexpat (CPython's bundled expat?)\" >&2; exit 1; fi; " &
    "if [ -z \"$ffiexpected\" ]; then echo \"python3: the staged interpreter did not report the libffi recipe's install directory\" >&2; exit 1; fi; " &
    "if [ -z \"$ffiloaded\" ]; then echo \"python3: _ctypes loaded no libffi\" >&2; exit 1; fi"

proc python3AwkCheck*(gawkInstallRoot: string): string =
  ## The configure step must run the gawk recipe's awk. `config.status` runs
  ## $AWK when that is set and otherwise the first `awk` on PATH, so this
  ## clears AWK, compares the directory of that `awk` with the gawk recipe's
  ## install directory, both resolved through symlinks, and fails the
  ## `set -e` script it runs in when they differ.
  "unset AWK; expected=$(cd -P " & quoteShell(gawkInstallRoot) & " && pwd -P) || " &
    "{ echo \"python3: the gawk recipe's install directory is missing\" >&2; exit 1; }; " &
    "awk=$(command -v awk) || { echo \"python3: no awk on PATH\" >&2; exit 1; }; " &
    "awk=$(cd -P \"${awk%/*}\" && pwd -P)/awk; " &
    "case $awk in \"$expected\"/*) ;; *) " &
    "echo \"python3: awk is not the gawk recipe's: $awk\" >&2; exit 1;; esac"

package python3Source:
  versions:
    "3.13.12":
      sourceRevision = "v3.13.12"
      sourceUrl = "https://www.python.org/ftp/python/3.13.12/Python-3.13.12.tgz"
      sourceRepository = "https://github.com/python/cpython"

  fetch:
    url: "https://www.python.org/ftp/python/3.13.12/Python-3.13.12.tgz"
    sha256: "12e7cb170ad2d1a69aee96a1cc7fc8de5b1e97a2bdac51683a3db016ec9a2996"
    extractStrip: 1

  nativeBuildDeps:
    "diff"
    "autoconf"
    "make"
    "pkg-config"
    "gcc >=11"
    # The install mirror normalizes the interpreter's RPATH so libpython is
    # found relative to the relocated source prefix.
    "patchelf"
    ## Configure generates Makefile.pre through awk while source Readline is
    ## on the library path. Keep the helper on the source toolchain runtime:
    ## gawk installs `awk` too. Do not also declare "awk", which would put
    ## another awk ahead of it on PATH.
    "gawk"

  buildDeps:
    "expat"
    "libffi"
    "libxcrypt"
    "ncurses"
    "openssl"
    "readline"
    "sqlite"
    "xz"
    "zlib"

  executable python3:
    discard

  build:
    setCurrentOwningPackageOverride("python3Source")
    try:
      let opts = @[
        "--enable-shared",
        "--disable-test-modules",
        "--with-ensurepip=no",
        "--with-platlibdir=lib",
        "--with-system-expat",
        # CPython 3.13 links `_decimal` against an installed libmpdec when
        # configure finds one and against its bundled copy otherwise. The
        # catalog has no libmpdec, so select the bundled copy explicitly;
        # whatever the host has installed then cannot change the build.
        "--with-system-libmpdec=no",
        "--without-static-libpython",
      ]
      # These optional modules require libraries that are not part of the
      # ReproOS runtime closure. Core Python, ctypes, SSL, sqlite, readline,
      # and lzma remain enabled, and the install step fails when any module
      # in `Python3RequiredModules` was not built.
      let pythonBuildEnv = @[
        ("PYTHONDONTWRITEBYTECODE", "1"),
        # CPython 3.13's configure recomputes `py_cv_module_<name>` from what
        # it finds unless the preset value is `n/a`; a preset `disabled`
        # becomes `yes` whenever the library is present. `n/a` is the one
        # value it keeps.
        ("py_cv_module__bz2", "n/a"),
        ("py_cv_module__dbm", "n/a"),
        ("py_cv_module__gdbm", "n/a"),
        ("py_cv_module__tkinter", "n/a"),
        ("py_cv_module_nis", "disabled"),
        # `_uuid` links libuuid when configure finds it. libuuid is not a
        # build dependency, so mark the module not available rather than let
        # the host decide; `uuid` then uses its pure-Python implementation.
        ("py_cv_module__uuid", "n/a"),
        # Configure runs a program that calls getaddrinfo for port 54321, and
        # glibc connects a UDP socket to each address it returns in order to
        # sort them. No packet is sent, but the build step declares no network
        # access and the engine refuses the connect. The program looks for a
        # defect that glibc's getaddrinfo does not have, so give configure the
        # answer it finds when the program runs.
        ("ac_cv_buggy_getaddrinfo", "no"),
      ]
      # CPython invokes its bootstrap interpreter with -E, so the environment
      # cannot prevent bytecode writes. Add -B to both build-time interpreters
      # before configure generates the Makefile.
      let pythonSourcePatches = @[
        python3AwkCheck(sourcePackageInstallRoot("gawk")),
        "sed -i 's|^PYTHON_FOR_REGEN?=@PYTHON_FOR_REGEN@$|PYTHON_FOR_REGEN?=@PYTHON_FOR_REGEN@ -B|' src/Makefile.pre.in",
        "sed -i 's|^PYTHON_FOR_BUILD=@PYTHON_FOR_BUILD@$|PYTHON_FOR_BUILD=@PYTHON_FOR_BUILD@ -B|' src/Makefile.pre.in",
        "sed -i 's|^PYTHON_FOR_FREEZE=@PYTHON_FOR_FREEZE@$|PYTHON_FOR_FREEZE=@PYTHON_FOR_FREEZE@ -B|' src/Makefile.pre.in",
        "sed -i 's|\\./$(BUILDPYTHON)|./$(BUILDPYTHON) -B|g' src/Makefile.pre.in",
        # `_blake2` uses libb2 when pkg-config finds it and its bundled
        # implementation otherwise, and configure has no option to choose.
        # The catalog has no libb2, so make configure's libb2 probe fail and
        # refuse a configure script the edit did not reach. LIBB2_CFLAGS or
        # LIBB2_LIBS in the environment would skip the probe and enable libb2
        # anyway, so the configure step clears them.
        "sed -i 's|^  ($PKG_CONFIG --exists --print-errors \"libb2\") 2>&5$|  false|' src/configure",
        "if grep -q 'exists --print-errors \"libb2\"' src/configure; then echo 'python3: the libb2 probe in configure was not disabled' >&2; exit 1; fi",
        "unset LIBB2_CFLAGS LIBB2_LIBS",
      ]
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = opts,
        extraEnv = pythonBuildEnv,
        srcPatches = pythonSourcePatches,
        postInstallCommands = @[Python3RequiredModulesCheck,
          python3LibraryCheck(sourcePackageInstallRoot("expat"),
            sourcePackageInstallRoot("libffi"))])
      discard pkg.executable("python3")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
