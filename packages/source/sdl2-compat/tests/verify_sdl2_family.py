"""Build and run a small SDL2 program against the catalog's SDL2 family only.

Run the source recipes first (`repro build packages/source/<name>` for sdl3,
sdl2-compat, sdl2-ttf, sdl2-image, sdl2-mixer and sdl2-net). This control then
compiles `sdl2_family_consumer.c` with the C compiler sdl2-compat's own build
recorded, against the headers and libraries those builds installed, and runs
it with SDL's dummy video and audio drivers.

It passes only if:

* the program links and runs, and reports the SDL2 API and each add-on at the
  version the recipes pin (so no other SDL2 on the host answered);
* every shared object the running program maps (the SDL libraries, what they
  link, and what SDL3 loads at run time) comes from a catalog install or from
  the C runtime of the compiler sdl2-compat was built with, never from the
  host's /usr or /lib (`ldd` and the program's own /proc/self/maps report);
* no family build's CMake cache records a header or library under the
  host's /usr or /lib;
* with sdl2-compat's `SDL.h` held back, the same compile fails instead of
  finding another SDL2 (no ambient fallback);
* with the catalog's libSDL3 held back, the program fails instead of
  running on some other SDL3.

Only this control's own build directory is written; produced files that it
holds back are renamed and always restored. Prints the receipt's path.
"""

import hashlib
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile

FAMILY = {
    # recipe: (library, version constant name in its repro.nim)
    "sdl2-compat": ("SDL2", "Sdl2CompatVersion"),
    "sdl2-ttf": ("SDL2_ttf", "Sdl2TtfVersion"),
    "sdl2-image": ("SDL2_image", "Sdl2ImageVersion"),
    "sdl2-mixer": ("SDL2_mixer", "Sdl2MixerVersion"),
    "sdl2-net": ("SDL2_net", "Sdl2NetVersion"),
}
REPORTED = {
    "sdl2-compat": "SDL2 API (linked)",
    "sdl2-ttf": "SDL2_ttf (linked)",
    "sdl2-image": "SDL2_image (linked)",
    "sdl2-mixer": "SDL2_mixer (linked)",
    "sdl2-net": "SDL2_net (linked)",
}


def digest(path):
    return hashlib.sha256(pathlib.Path(path).read_bytes()).hexdigest()


# A configure probe that settled on the host: a header or library path under
# /usr or /lib, as a value, a list element or an -I/-L flag.
HOST_PATH = re.compile(r"(?:^|[=;\s]|-[IL])(/usr(?:/local)?/(?:include|lib)\S*|/lib\S*)")


def cmake_cache(recipe):
    """The CMake cache of a recipe's build. `cmake_package` configures in
    `build/` beside the recipe (a target-keyed subdirectory when cross
    building)."""
    found = sorted(recipe.glob("build/**/CMakeCache.txt"),
                   key=lambda path: (len(path.parts), str(path)))
    assert found, f"{recipe.name}'s build recorded no CMakeCache.txt"
    return found[0]


def host_paths(cache):
    """Cache entries whose value names a host header or library. GNUInstallDirs'
    CMAKE_INSTALL_* entries are install destinations, not probe results
    (CMAKE_INSTALL_OLDINCLUDEDIR defaults to /usr/include)."""
    hits = []
    for line in cache.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith(("//", "#", "CMAKE_INSTALL_")) or "=" not in line:
            continue
        if HOST_PATH.search(line.split("=", 1)[1]):
            hits.append(line)
    return hits


def catalog_library_dirs(source_root):
    """Every library directory a catalog build installed: `lib`, `lib64`
    (libjpeg installs there) and multiarch `lib/<triple>` directories, each
    under some recipe's `.repro/output/install/usr`. Nothing outside those
    trees counts as a catalog library."""
    patterns = ("*/.repro/output/install/usr/lib",
                "*/.repro/output/install/usr/lib64",
                "*/.repro/output/install/usr/lib/*-linux-gnu*")
    return sorted({str(path) for pattern in patterns
                   for path in source_root.glob(pattern) if path.is_dir()})


def toolchain_runtime_dirs(compiler):
    """The directories of the C runtime the compiler links against: its
    glibc (libc, libm, the dynamic loader) and libgcc_s."""
    dirs = set()
    for name in ("libc.so.6", "libm.so.6", "libgcc_s.so.1"):
        out = subprocess.run([str(compiler), f"-print-file-name={name}"],
                             capture_output=True, text=True, check=False)
        path = out.stdout.strip()
        if os.path.isabs(path) and os.path.exists(path):
            dirs.add(os.path.dirname(os.path.realpath(path)))
    assert dirs, f"{compiler} names no C runtime directory"
    return sorted(dirs)


# The C runtime the compiler links into every program. Only these may come
# from the compiler's runtime directories, which in path mode are the
# host's own library directory (for example /usr/lib/x86_64-linux-gnu).
C_RUNTIME = ("libc.so", "libm.so", "libmvec.so", "libdl.so", "libpthread.so",
             "librt.so", "libresolv.so", "libutil.so", "ld-linux",
             "libgcc_s.so")


def foreign_libraries(loaded, catalog_libdirs, runtime_dirs):
    """The mapped objects that are neither in a catalog install nor the C
    runtime (by name) from the compiler's runtime directories."""
    foreign = []
    for path in loaded:
        real = os.path.realpath(path)
        if any(path.startswith(d + "/") or real.startswith(d + "/")
               for d in catalog_libdirs):
            continue
        base = os.path.basename(path)
        if base.startswith(C_RUNTIME) and any(
                real.startswith(d + "/") or path.startswith(d + "/")
                for d in runtime_dirs):
            continue
        foreign.append(path)
    return foreign


def self_test():
    """`--self-test`: catalog_library_dirs takes lib, lib64 and multiarch
    dirs of catalog installs and nothing else; foreign_libraries refuses a
    host library that sits beside the compiler's C runtime."""
    root = pathlib.Path(tempfile.mkdtemp(prefix="sdl2-family-selftest-"))
    try:
        usr = root / "x/.repro/output/install/usr"
        for d in ["lib", "lib64", "lib/x86_64-linux-gnu", "share"]:
            (usr / d).mkdir(parents=True)
        (root / "y/build/lib").mkdir(parents=True)
        got = catalog_library_dirs(root)
        want = sorted(str(usr / d) for d in
                      ["lib", "lib64", "lib/x86_64-linux-gnu"])
        assert got == want, f"catalog_library_dirs: {got} != {want}"
        # A host library next to the C runtime (path mode) is foreign; the
        # C runtime itself and catalog libraries are not.
        host = root / "host/usr/lib/x86_64-linux-gnu"
        host.mkdir(parents=True)
        loaded = [str(host / "libc.so.6"), str(host / "ld-linux-x86-64.so.2"),
                  str(host / "libX11.so.6.4.0"), str(usr / "lib/libSDL3.so.0"),
                  "/usr/lib/libfoo.so.1"]
        got = foreign_libraries(loaded, want, [str(host)])
        assert got == [str(host / "libX11.so.6.4.0"), "/usr/lib/libfoo.so.1"], (
            f"foreign_libraries: {got}")
    finally:
        import shutil
        shutil.rmtree(root)
    print("self-test ok")


def pinned_version(recipe_dir, constant):
    text = (recipe_dir / "repro.nim").read_text(encoding="utf-8")
    match = re.search(constant + r'\*\s*=\s*"([^"]+)"', text)
    assert match, f"{recipe_dir.name}: no {constant} in repro.nim"
    return match.group(1)


def main():
    here = pathlib.Path(__file__).resolve().parent
    source_root = here.parent.parent
    install = lambda name: source_root / name / ".repro/output/install/usr"
    prefixes = {name: install(name) for name in ["sdl3", *FAMILY]}
    for name, prefix in prefixes.items():
        assert prefix.is_dir(), f"build packages/source/{name} first ({prefix})"

    # Every catalog library directory a dependency's build installed: the
    # only places the consumer may load a library from.
    catalog_libdirs = catalog_library_dirs(source_root)
    cache = cmake_cache(source_root / "sdl2-compat")
    compiler = None
    for line in cache.read_text(encoding="utf-8").splitlines():
        if line.startswith(("CMAKE_C_COMPILER:FILEPATH=", "CMAKE_C_COMPILER:STRING=")):
            compiler = pathlib.Path(line.split("=", 1)[1])
    assert compiler and compiler.is_absolute() and compiler.is_file(), (
        "sdl2-compat's build must record its C compiler")

    sdl_header = prefixes["sdl2-compat"] / "include/SDL2/SDL.h"
    sdl3_lib = prefixes["sdl3"] / "lib/libSDL3.so.0"
    assert sdl_header.is_file() and sdl3_lib.exists()
    logs = source_root.parent.parent / "build/test-logs"
    logs.mkdir(parents=True, exist_ok=True)
    work = pathlib.Path(tempfile.mkdtemp(prefix="sdl2-family-", dir=logs))
    binary = work / "sdl2_family_consumer"
    includes = [f"-I{prefixes[name] / 'include/SDL2'}" for name in FAMILY]
    libdirs = [f"-L{prefixes[name] / 'lib'}" for name in FAMILY]
    rpaths = [f"-Wl,-rpath,{d}" for d in catalog_libdirs]
    rpath_links = [f"-Wl,-rpath-link,{d}" for d in catalog_libdirs]
    command = [str(compiler), "-std=gnu11", "-D_REENTRANT", *includes,
               str(here / "sdl2_family_consumer.c"), "-o", str(binary),
               *libdirs, "-lSDL2_ttf", "-lSDL2_image", "-lSDL2_mixer",
               "-lSDL2_net", "-lSDL2", *rpaths, *rpath_links]
    env = dict(os.environ, SDL_VIDEODRIVER="dummy", SDL_AUDIODRIVER="dummy",
               LD_LIBRARY_PATH=str(prefixes["sdl3"] / "lib"))
    outcomes = []

    def run(argv, name, environment=None):
        log = work / (name + ".log")
        with log.open("wb") as stream:
            result = subprocess.run(argv, stdout=stream, stderr=subprocess.STDOUT,
                                    env=environment, timeout=120, check=False)
        outcomes.append({"name": name, "argv": argv, "exitCode": result.returncode,
                         "log": str(log), "logSha256": digest(log)})
        return result.returncode, log.read_text(encoding="utf-8", errors="replace")

    code, text = run(command, "compile-positive")
    assert code == 0, f"the consumer did not compile and link:\n{text}"
    code, text = run([str(binary)], "execute-positive", env)
    print(text)
    assert code == 0, "the consumer's checks failed; see the log above"
    for name, (library, constant) in FAMILY.items():
        # sdl2-compat reports the SDL2 API version it implements, which is
        # its own release number.
        want = pinned_version(source_root / name, constant)
        line = f"{REPORTED[name]} {want}"
        assert line in text, f"{library}: expected '{line}' in the program's output"
    loaded = [l.split(" ", 1)[1] for l in text.splitlines() if l.startswith("loaded ")]
    assert any(p.endswith("libSDL3.so.0") or "/libSDL3.so" in p for p in loaded), (
        "sdl2-compat did not load SDL3")
    # Every shared object the running program mapped (what SDL3 links and
    # loads included) is a catalog library, or the C runtime of the
    # compiler sdl2-compat's build used (glibc, libgcc_s).
    runtime_dirs = toolchain_runtime_dirs(compiler)
    foreign = foreign_libraries(loaded, catalog_libdirs, runtime_dirs)
    assert not foreign, (
        f"neither catalog libraries nor the compiler's C runtime: {foreign}")
    code, ldd = run(["ldd", str(binary)], "ldd", env)
    assert code == 0
    for line in ldd.splitlines():
        match = re.match(r"\s*(\S+) => (\S+)", line)
        if not match or not match.group(1).startswith((
                "libSDL", "libfreetype", "libharfbuzz", "libpng", "libjpeg",
                "libtiff", "libavif", "libogg", "libvorbis", "libX", "libxcb",
                "libasound", "libpulse", "libudev", "libusb", "libz.")):
            continue
        assert any(match.group(2).startswith(d + "/") for d in catalog_libdirs), (
            f"{match.group(1)} resolves to {match.group(2)}, outside the catalog")

    # No configure probe of the family settled on a host header or library.
    for name in prefixes:
        cache = cmake_cache(source_root / name)
        hits = host_paths(cache)
        assert not hits, f"{cache}: host paths {hits}"

    # Negative controls: hold back a produced input; the same steps must fail.
    held = sdl_header.with_name(sdl_header.name + ".control-held")
    assert not held.exists()
    sdl_header.rename(held)
    try:
        # A separate output, so the failed compile cannot delete the consumer
        # that the next control runs.
        control = [str(work / "missing-sdl-header") if arg == str(binary) else arg
                   for arg in command]
        code, text = run(control, "missing-sdl-header")
        assert code != 0 and "SDL.h" in text, (
            "with sdl2-compat's SDL.h held back the compile found another SDL2")
    finally:
        held.rename(sdl_header)
    assert binary.is_file()
    # The build's RUNPATH (and LD_LIBRARY_PATH here) both lead to the
    # catalog's SDL3, so hold that library itself back: with it gone the
    # program must fail rather than run on some other SDL3.
    sdl3_real = sdl3_lib.resolve()
    held_sdl3 = sdl3_real.with_name(sdl3_real.name + ".control-held")
    assert not held_sdl3.exists()
    sdl3_real.rename(held_sdl3)
    try:
        code, text = run([str(binary)], "missing-sdl3", env)
        assert code != 0, "with the catalog's SDL3 held back the program still ran"
    finally:
        held_sdl3.rename(sdl3_real)

    receipt = {
        "verifierSha256": digest(__file__),
        "compiler": str(compiler), "compilerSha256": digest(compiler),
        "consumerSourceSha256": digest(here / "sdl2_family_consumer.c"),
        "recipes": {name: digest(source_root / name / "repro.nim")
                    for name in prefixes},
        "catalogLibraryDirs": catalog_libdirs,
        "toolchainRuntimeDirs": runtime_dirs,
        "loadedLibraries": loaded,
        "binarySha256": digest(binary),
        "commands": outcomes,
    }
    (work / "qualification.json").write_text(
        json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print(work / "qualification.json")


if __name__ == "__main__":
    if sys.argv[1:] == ["--self-test"]:
        sys.exit(self_test())
    sys.exit(main())
