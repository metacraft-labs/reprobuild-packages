"""Build and run a small SDL2 program against the catalog's SDL2 family only.

Run the source recipes first (`repro build packages/source/<name>` for sdl3,
sdl2-compat and sdl2-ttf, after their dependencies). This control then checks
the installs the way the catalog's SDL2 programs reach them:

* `pkg-config` answers from catalog `.pc` files alone: `sdl2` (the
  `sdl2.pc` the recipe installs), `sdl2-compat` and `SDL2_ttf` report the
  versions the recipes pin, and `pkg-config --cflags sdl2 SDL2_ttf`, the
  query Neverball's build makes, names only catalog paths;
* `sdl2_family_consumer.c`, compiled with the C compiler sdl2-compat's own
  build recorded and those flags, runs on SDL's dummy video and audio
  drivers: it reports the SDL2 API and SDL2_ttf at the pinned versions, the
  catalog's FreeType, no HarfBuzz (the recipe builds without it), creates a
  window, plays a tone and renders a line of text;
* when the host has Xvfb, the same program runs on SDL's X11 driver against
  an Xvfb server, with the catalog's library directories on the library
  path (the host's Mesa serves GL, and its own dependencies resolve through
  that path); without Xvfb that step is recorded as skipped;
* a CMake project that calls `find_package(SDL2 REQUIRED)` (as OpenTTD
  does) and `find_package(SDL2_ttf REQUIRED)`, with the family's installs
  as its only prefixes, builds the same program, and it runs;
* every library of the family and its dependencies that the program maps
  (the SDL3 that sdl2-compat opens at run time, FreeType, libX11 and its
  extensions, libxcb, libasound, libusb, libudev and libglvnd's libraries)
  comes from a catalog install, never from the host's /usr or /lib (whose
  own libSDL2 is SDL 2.30). Two kinds are not checked: the zlib and libpng
  the catalog's FreeType links, which its `=auto` configure probes take
  from the host, and on X11 the host's Mesa GL driver with what it maps;
* no family build's CMake cache records a header or library under the
  host's /usr or /lib;
* negative controls: with sdl2-compat's `SDL.h` held back the compile
  fails; with sdl2-compat's `.pc` files held back (`sdl2.pc`, and
  `sdl2-compat.pc`, whose `Provides: sdl2` pkgconf resolves)
  `pkg-config --cflags sdl2 SDL2_ttf` fails (`SDL2_ttf.pc` requires
  `sdl2`); with the catalog's `libSDL3.so*` held back sdl2-compat fails to
  load SDL3 and the program stops; and without the family's prefixes
  `find_package(SDL2)` fails.

The font is the first TrueType font found in the host's font directories, a
data file only. Only this control's own build directory is written; produced
files that it holds back are renamed and always restored. Prints the
receipt's path.
"""

import hashlib
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import time


def digest(path):
    return hashlib.sha256(pathlib.Path(path).read_bytes()).hexdigest()


# A configure probe that settled on the host: a header or library path under
# /usr or /lib, as a value, a list element or an -I/-L flag.
HOST_PATH = re.compile(r"(?:^|[=;\s]|-[IL])(/usr(?:/local)?/(?:include|lib)\S*|/lib\S*)")

HOST_PREFIXES = "/;/usr;/usr/local;/opt"

FAMILY = ["sdl3", "sdl2-compat", "sdl2-ttf"]

# Libraries of the family and its dependencies that catalog recipes build:
# wherever the program maps one, it must be the catalog's.
CATALOG_LIBRARIES = ("libSDL2-2.0.", "libSDL2_ttf", "libSDL3.", "libfreetype.",
                     "libX11.", "libX11-xcb.", "libXext.", "libXrandr.",
                     "libXrender.", "libxcb.", "libXau.", "libXdmcp.",
                     "libasound.", "libusb-1.0.", "libudev.", "libGL.",
                     "libGLX.", "libGLdispatch.", "libEGL.", "libOpenGL.",
                     "libGLESv2.")

CMAKE_PROJECT = """cmake_minimum_required(VERSION 3.16)
project(sdl2_find_consumer C)
find_package(SDL2 REQUIRED)
find_package(SDL2_ttf REQUIRED)
message(STATUS "SDL2_DIR=${SDL2_DIR}")
message(STATUS "SDL2_ttf_DIR=${SDL2_ttf_DIR}")
add_executable(sdl2_find_consumer "%s")
target_link_libraries(sdl2_find_consumer PRIVATE SDL2_ttf::SDL2_ttf SDL2::SDL2)
"""

FONT_DIRS = ["/usr/share/fonts", "/usr/local/share/fonts"]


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


def cache_value(cache, key):
    for line in cache.read_text(encoding="utf-8").splitlines():
        if line.startswith(key + ":"):
            return line.split("=", 1)[1]
    return None


def pinned_version(recipe, constant):
    text = (recipe / "repro.nim").read_text(encoding="utf-8")
    match = re.search(constant + r'\*\s*=\s*"([^"]+)"', text)
    assert match, f"{recipe.name}: no {constant} in repro.nim"
    return match.group(1)


def free_display():
    for number in range(87, 200):
        if not os.path.exists(f"/tmp/.X11-unix/X{number}") and \
                not os.path.exists(f"/tmp/.X{number}-lock"):
            return number
    raise AssertionError("no free X display number")


def find_font():
    for root in FONT_DIRS:
        for path in sorted(pathlib.Path(root).glob("**/*.ttf")):
            if path.is_file():
                return path
    return None


def main():
    here = pathlib.Path(__file__).resolve().parent
    source_root = here.parent.parent
    recipes = {name: source_root / name for name in FAMILY}
    prefixes = {name: recipe / ".repro/output/install/usr"
                for name, recipe in recipes.items()}
    for name, prefix in prefixes.items():
        assert prefix.is_dir(), f"build packages/source/{name} first ({prefix})"
    versions = {
        "sdl2": pinned_version(recipes["sdl2-compat"], "Sdl2CompatVersion"),
        "SDL2_ttf": pinned_version(recipes["sdl2-ttf"], "Sdl2TtfVersion"),
        "sdl3": pinned_version(recipes["sdl3"], "Sdl3Version"),
        "freetype": None,
    }
    catalog_libdirs = sorted(
        str(path) for path in source_root.glob("*/.repro/output/install/usr/lib")
        if path.is_dir())
    catalog_pkgconfig = sorted(
        str(path) for pattern in ("*/.repro/output/install/usr/lib/pkgconfig",
                                  "*/.repro/output/install/usr/share/pkgconfig")
        for path in source_root.glob(pattern) if path.is_dir())

    caches = {name: cmake_cache(recipe) for name, recipe in recipes.items()}
    for name, cache in caches.items():
        hits = host_paths(cache)
        assert not hits, f"{cache}: configure found host paths {hits}"
    ttf_freetype = cache_value(caches["sdl2-ttf"], "FREETYPE_LIBRARY_RELEASE") or \
        cache_value(caches["sdl2-ttf"], "FREETYPE_LIBRARY")
    assert ttf_freetype and pathlib.Path(ttf_freetype).resolve().is_relative_to(
        source_root / "freetype"), f"SDL2_ttf's FreeType is {ttf_freetype}"
    compiler = pathlib.Path(cache_value(caches["sdl2-compat"], "CMAKE_C_COMPILER") or "")
    assert compiler.is_absolute() and compiler.is_file(), (
        "sdl2-compat's build must record its C compiler")
    cmake = pathlib.Path(cache_value(caches["sdl2-compat"], "CMAKE_COMMAND") or "")
    assert cmake.is_absolute() and cmake.is_file()
    ninja = cache_value(caches["sdl2-compat"], "CMAKE_MAKE_PROGRAM")
    pkg_config = shutil.which("pkg-config")
    assert pkg_config, "pkg-config is needed on PATH"
    font = find_font()
    assert font, "no TrueType font under " + ", ".join(FONT_DIRS)

    logs = source_root.parent.parent / "build/test-logs"
    logs.mkdir(parents=True, exist_ok=True)
    work = pathlib.Path(tempfile.mkdtemp(prefix="sdl2-family-", dir=logs))
    outcomes = []
    dummy = dict(os.environ, SDL_VIDEODRIVER="dummy", SDL_AUDIODRIVER="dummy",
                 SDL_VIDEO_DRIVER="dummy", SDL_AUDIO_DRIVER="dummy")
    dummy.pop("DISPLAY", None)
    dummy.pop("WAYLAND_DISPLAY", None)

    def run(argv, name, env=None, cwd=None):
        log = work / (name + ".log")
        with log.open("wb") as stream:
            result = subprocess.run(argv, stdout=stream, stderr=subprocess.STDOUT,
                                    env=env, cwd=cwd, timeout=300, check=False)
        outcomes.append({"name": name, "argv": argv, "exitCode": result.returncode,
                         "log": str(log), "logSha256": digest(log)})
        return result.returncode, log.read_text(encoding="utf-8", errors="replace")

    def in_catalog(path):
        return any(path.startswith(d + "/") for d in catalog_libdirs) or \
            pathlib.Path(path).resolve().is_relative_to(source_root)

    def check_run(text, what):
        assert f"SDL2 API (linked) {versions['sdl2']}" in text, (
            f"{what}: not the SDL2 API {versions['sdl2']}")
        assert f"SDL2_ttf (linked) {versions['SDL2_ttf']}" in text, (
            f"{what}: not SDL2_ttf {versions['SDL2_ttf']}")
        if versions["freetype"]:
            assert f"FreeType {versions['freetype']}" in text, (
                f"{what}: not the catalog's FreeType {versions['freetype']}")
        assert "HarfBuzz 0.0.0" in text, f"{what}: SDL2_ttf was built with HarfBuzz"
        assert "ok: render text" in text, f"{what}: no text rendered"
        assert "0 failure(s)" in text, f"{what}: a check failed"
        loaded = [line.split(" ", 1)[1] for line in text.splitlines()
                  if line.startswith("loaded ")]
        names = [pathlib.Path(p).name for p in loaded]
        for wanted in ("libSDL2-2.0.", "libSDL3.", "libSDL2_ttf", "libfreetype."):
            assert any(n.startswith(wanted) for n in names), (
                f"{what}: {wanted}* is not mapped: {names}")
        for path in loaded:
            if pathlib.Path(path).name.startswith(CATALOG_LIBRARIES):
                assert in_catalog(path), f"{what}: {path} is not a catalog library"
        return loaded

    # 1. pkg-config, from catalog `.pc` files alone.
    pc_env = dict(os.environ, PKG_CONFIG_PATH="",
                  PKG_CONFIG_LIBDIR=os.pathsep.join(catalog_pkgconfig))
    for module, want in [("sdl2", versions["sdl2"]),
                         ("sdl2-compat", versions["sdl2"]),
                         ("SDL2_ttf", versions["SDL2_ttf"]),
                         ("sdl3", versions["sdl3"])]:
        code, text = run([pkg_config, "--modversion", module],
                         f"pkg-config-modversion-{module}", pc_env)
        assert code == 0 and text.strip() == want, f"{module}: {text}"
    code, text = run([pkg_config, "--modversion", "freetype2"],
                     "pkg-config-modversion-freetype2", pc_env)
    assert code == 0, text
    # freetype2.pc carries libtool's version; the library reports its own.
    code, cflags = run([pkg_config, "--cflags", "sdl2", "SDL2_ttf"],
                       "pkg-config-cflags", pc_env)
    assert code == 0, cflags
    code, libs = run([pkg_config, "--libs", "sdl2", "SDL2_ttf"],
                     "pkg-config-libs", pc_env)
    assert code == 0, libs
    flags = cflags.split() + libs.split()
    paths = [flag[2:] for flag in flags if flag.startswith(("-I", "-L"))]
    assert paths, flags
    for path in paths:
        assert pathlib.Path(path).resolve().is_relative_to(source_root), (
            f"pkg-config names {path}, outside the catalog's builds")
    assert "-lSDL2" in libs.split() and "-lSDL2_ttf" in libs.split(), libs

    # 2. By hand, with those flags, on the dummy drivers.
    binary = work / "sdl2_family_consumer"
    rpaths = [f"-Wl,-rpath,{d}" for d in catalog_libdirs]
    command = [str(compiler), "-std=gnu11", *cflags.split(),
               str(here / "sdl2_family_consumer.c"), "-o", str(binary),
               *libs.split(), *rpaths]
    code, text = run(command, "compile-positive")
    assert code == 0, f"the consumer did not compile and link:\n{text}"
    code, text = run([str(binary), str(font)], "execute-dummy", dummy)
    print(text)
    assert code == 0, "the consumer's checks failed; see the log above"
    match = re.search(r"^FreeType (\d+\.\d+\.\d+)$", text, re.M)
    freetype_reported = match.group(1) if match else None
    freetype_pinned = None
    match = re.search(r'^\s*"(\d+\.\d+\.\d+)":', (source_root / "freetype/repro.nim")
                      .read_text(encoding="utf-8"), re.M)
    if match:
        freetype_pinned = match.group(1)
        versions["freetype"] = freetype_pinned
    loaded_dummy = check_run(text, "dummy drivers")
    assert "video driver dummy, audio driver dummy" in text, text

    # 3. On the X11 driver, against an Xvfb server.
    xvfb = shutil.which("Xvfb")
    x11 = {"status": "skipped: no Xvfb on PATH"}
    if xvfb:
        display = free_display()
        server = subprocess.Popen([xvfb, f":{display}", "-screen", "0", "640x480x24",
                                   "-nolisten", "tcp"],
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            for _ in range(100):
                if os.path.exists(f"/tmp/.X11-unix/X{display}"):
                    break
                time.sleep(0.1)
            assert os.path.exists(f"/tmp/.X11-unix/X{display}"), "Xvfb did not start"
            # The GL vendor library libglvnd loads is the host's Mesa (no
            # catalog mesa build is part of this control), and it maps its
            # own dependencies through the library path, not through the
            # consumer's RUNPATH. With the catalog's directories on that
            # path, as a composed system has them, the ones the catalog
            # builds (libX11-xcb, libxcb) are the catalog's here too.
            x_env = dict(dummy, DISPLAY=f":{display}", SDL_VIDEODRIVER="x11",
                         SDL_VIDEO_DRIVER="x11",
                         LD_LIBRARY_PATH=os.pathsep.join(catalog_libdirs))
            code, text = run([str(binary), str(font)], "execute-x11", x_env)
            print(text)
            assert code == 0, "the consumer's checks failed on X11; see above"
            assert "video driver x11, audio driver dummy" in text, text
            x11 = {"status": "ran", "display": display,
                   "loaded": check_run(text, "X11 driver")}
        finally:
            server.terminate()
            server.wait(timeout=30)

    # 4. Through CMake, as OpenTTD finds SDL2.
    project = work / "find-sdl2"
    project.mkdir()
    (project / "CMakeLists.txt").write_text(
        CMAKE_PROJECT % (here / "sdl2_family_consumer.c"), encoding="utf-8")
    family_prefixes = ";".join(str(prefixes[name]) for name in FAMILY)
    dependency_prefixes = ";".join(
        str(path.parent) for path in sorted(
            source_root.glob("*/.repro/output/install/usr/lib")) if path.is_dir())
    configure = [str(cmake), "-S", str(project), "-B", str(project / "build"),
                 "-G", "Ninja", f"-DCMAKE_C_COMPILER={compiler}",
                 f"-DCMAKE_PREFIX_PATH={family_prefixes};{dependency_prefixes}",
                 f"-DCMAKE_IGNORE_PREFIX_PATH={HOST_PREFIXES}"]
    if ninja:
        configure.append(f"-DCMAKE_MAKE_PROGRAM={ninja}")
    code, text = run(configure, "cmake-find-sdl2")
    assert code == 0, f"find_package(SDL2) failed:\n{text}"
    found = dict(re.findall(r"-- (SDL2_DIR|SDL2_ttf_DIR)=(\S+)", text))
    assert pathlib.Path(found["SDL2_DIR"]).resolve().is_relative_to(
        recipes["sdl2-compat"]), found
    assert pathlib.Path(found["SDL2_ttf_DIR"]).resolve().is_relative_to(
        recipes["sdl2-ttf"]), found
    code, text = run([str(cmake), "--build", str(project / "build")], "cmake-build")
    assert code == 0, f"the find_package(SDL2) consumer did not build:\n{text}"
    cmake_binary = project / "build/sdl2_find_consumer"
    code, text = run([str(cmake_binary), str(font)], "cmake-execute", dummy)
    assert code == 0, text
    check_run(text, "CMake consumer")

    # 5. Negative controls: hold back a produced input; the same steps fail.
    # The engine's install mirror rewrites `sdl2.pc`'s `prefix=` but keeps
    # CMake's absolute `includedir`, which names the build's own
    # `build/out/usr` (this recipe's output too), so the compile reaches
    # SDL.h there. Every copy an -I directory of the compile or the install
    # prefix holds is held back together. pkgconf resolves `sdl2` through
    # the `Provides: sdl2` line of `sdl2-compat.pc` too, so both `.pc` files
    # are held back together.
    include_dirs = [flag[2:] for flag in cflags.split() if flag.startswith("-I")]
    sdl_headers = sorted({path for path in
                          [prefixes["sdl2-compat"] / "include/SDL2/SDL.h",
                           *(pathlib.Path(d) / "SDL.h" for d in include_dirs)]
                          if path.is_file()})
    assert sdl_headers
    sdl2_pcs = [prefixes["sdl2-compat"] / "lib/pkgconfig" / name
                for name in ("sdl2.pc", "sdl2-compat.pc")]
    for held_paths, name, needle, step in [
            (sdl_headers, "missing-sdl-header", "SDL.h", "compile"),
            (sdl2_pcs, "missing-sdl2-pc", "sdl2", "pkg-config")]:
        held = []
        try:
            for held_path in held_paths:
                assert held_path.is_file(), held_path
                hold = held_path.with_name(held_path.name + ".control-held")
                assert not hold.exists()
                held_path.rename(hold)
                held.append((hold, held_path))
            if step == "compile":
                control = [str(work / name) if arg == str(binary) else arg
                           for arg in command]
                code, text = run(control, name)
            else:
                code, text = run([pkg_config, "--print-errors", "--cflags", "sdl2",
                                  "SDL2_ttf"], name, pc_env)
            assert code != 0 and needle in text, (
                f"with {held_paths[0].name} held back the {step} found another SDL2")
        finally:
            for hold, held_path in held:
                hold.rename(held_path)
    sdl3_files = [path for path in recipes["sdl3"].glob("**/libSDL3.so*")
                  if path.is_file() or path.is_symlink()]
    assert sdl3_files
    held_files = []
    try:
        for path in sdl3_files:
            target = path.with_name(path.name + ".control-held")
            assert not target.exists()
            path.rename(target)
            held_files.append((target, path))
        code, text = run([str(binary), str(font)], "missing-sdl3", dummy)
        assert code != 0 and "Failed loading SDL3" in text, (
            "with the catalog's SDL3 held back the program still ran")
    finally:
        for target, path in held_files:
            target.rename(path)
    unprefixed = [arg for arg in configure if not arg.startswith("-DCMAKE_PREFIX_PATH=")]
    unprefixed[unprefixed.index(str(project / "build"))] = str(project / "build-unprefixed")
    code, text = run(unprefixed, "cmake-without-prefix")
    assert code != 0 and "SDL2" in text, (
        "without the family's prefixes find_package(SDL2) found another SDL2")

    receipt = {
        "compiler": str(compiler), "compilerSha256": digest(compiler),
        "cmake": str(cmake),
        "consumerSourceSha256": digest(here / "sdl2_family_consumer.c"),
        "recipes": {name: digest(recipe / "repro.nim")
                    for name, recipe in recipes.items()},
        "versions": versions,
        "freetypeReported": freetype_reported,
        "font": str(font),
        "pkgConfigCflags": cflags.split(),
        "pkgConfigLibs": libs.split(),
        "sdl2TtfFreetype": ttf_freetype,
        "cmakePackages": found,
        "loadedOnDummyDrivers": loaded_dummy,
        "x11": x11,
        "catalogLibraryDirs": catalog_libdirs,
        "binarySha256": digest(binary),
        "commands": outcomes,
    }
    (work / "qualification.json").write_text(
        json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print(work / "qualification.json")


if __name__ == "__main__":
    sys.exit(main())
