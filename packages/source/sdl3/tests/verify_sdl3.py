"""Build and run a small SDL3 program against the catalog's sdl3 only.

Run the source recipe first (`repro build packages/source/sdl3`, after the
catalog's alsa-lib, X11 libraries, eudev, libusb and libglvnd). This control
then checks the install the way its consumers reach it:

* `sdl3_consumer.c`, compiled with the C compiler SDL3's own build recorded
  and the flags `pkg-config sdl3` gives from catalog `.pc` files alone,
  reports the version the recipe pins, was built with the X11, offscreen and
  dummy video drivers and the ALSA, disk and dummy audio drivers, and on
  SDL's dummy drivers creates a window and a software renderer, reads a
  drawn pixel back and plays a tone;
* when the host has Xvfb, the same program runs on SDL's X11 driver against
  an Xvfb server and loads the OpenGL library through SDL, with the
  catalog's library directories on the library path (the host's Mesa serves
  GL, and its own dependencies resolve through that path); without Xvfb
  that step is recorded as skipped;
* a CMake project that calls `find_package(SDL3 REQUIRED CONFIG)` with this
  install as its only prefix builds the same program, and it runs;
* every library of SDL3 and its dependencies that the program maps
  (libSDL3, libX11 and its extensions, libxcb, libasound, libusb, libudev,
  libglvnd's libraries) comes from a catalog install, never from the host's
  /usr or /lib; libSDL3's own DT_NEEDED entries resolve the same way. The
  host's Mesa GL driver and what it maps beyond those are not checked;
* SDL3's CMake cache records no header or library under the host's /usr or
  /lib, and its X11, ALSA, libusb, libudev and OpenGL-header probes settled
  on the catalog's builds;
* negative controls: with `SDL3/SDL.h` held back the compile fails, with
  `libSDL3.so.0` held back the program does not start, and without the
  catalog's `.pc` files or prefix neither pkg-config nor CMake finds an
  SDL3.

Only this control's own build directory is written; produced files that it
holds back are renamed and always restored. Prints the receipt's path.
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

# Libraries of SDL3 and its dependencies that catalog recipes build:
# wherever SDL maps one, it must be the catalog's.
CATALOG_LIBRARIES = ("libSDL3.", "libX11.", "libX11-xcb.", "libXext.",
                     "libXrandr.", "libXrender.", "libxcb.", "libXau.",
                     "libXdmcp.", "libasound.", "libusb-1.0.", "libudev.",
                     "libGL.", "libGLX.", "libGLdispatch.", "libEGL.",
                     "libOpenGL.", "libGLESv2.")

CMAKE_PROJECT = """cmake_minimum_required(VERSION 3.16)
project(sdl3_find_consumer C)
find_package(SDL3 REQUIRED CONFIG)
message(STATUS "SDL3_DIR=${SDL3_DIR}")
add_executable(sdl3_find_consumer "%s")
target_link_libraries(sdl3_find_consumer PRIVATE SDL3::SDL3)
"""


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


def free_display():
    for number in range(87, 200):
        if not os.path.exists(f"/tmp/.X11-unix/X{number}") and \
                not os.path.exists(f"/tmp/.X{number}-lock"):
            return number
    raise AssertionError("no free X display number")


def main():
    here = pathlib.Path(__file__).resolve().parent
    recipe = here.parent
    source_root = recipe.parent
    prefix = recipe / ".repro/output/install/usr"
    header = prefix / "include/SDL3/SDL.h"
    library = prefix / "lib/libSDL3.so.0"
    assert header.is_file() and library.exists(), (
        "build packages/source/sdl3 first")
    version = re.search(r'Sdl3Version\*\s*=\s*"([^"]+)"',
                        (recipe / "repro.nim").read_text(encoding="utf-8")).group(1)
    catalog_libdirs = sorted(
        str(path) for path in source_root.glob("*/.repro/output/install/usr/lib")
        if path.is_dir())
    catalog_pkgconfig = sorted(
        str(path) for pattern in ("*/.repro/output/install/usr/lib/pkgconfig",
                                  "*/.repro/output/install/usr/share/pkgconfig")
        for path in source_root.glob(pattern) if path.is_dir())

    cache = cmake_cache(recipe)
    hits = host_paths(cache)
    assert not hits, f"{cache}: configure found host paths {hits}"
    probes = {}
    for key in ("X11_X11_LIB", "X11_X11_INCLUDE_PATH", "ALSA_LIBRARY",
                "ALSA_INCLUDE_DIR", "LibUSB_LIBRARY", "LibUSB_INCLUDE_PATH",
                "UDEV_LIB", "OPENGL_INCLUDE_DIR"):
        probes[key] = cache_value(cache, key)
    for key in ("X11_X11_LIB", "ALSA_LIBRARY", "LibUSB_LIBRARY", "UDEV_LIB",
                "OPENGL_INCLUDE_DIR"):
        value = probes[key]
        assert value and pathlib.Path(value).resolve().is_relative_to(source_root), (
            f"SDL3's {key} is {value}, not a catalog build")
    compiler = pathlib.Path(cache_value(cache, "CMAKE_C_COMPILER") or "")
    assert compiler.is_absolute() and compiler.is_file(), (
        "SDL3's build must record its C compiler")
    cmake = pathlib.Path(cache_value(cache, "CMAKE_COMMAND") or "")
    assert cmake.is_absolute() and cmake.is_file(), "SDL3's build must record its CMake"
    ninja = cache_value(cache, "CMAKE_MAKE_PROGRAM")
    pkg_config = shutil.which("pkg-config")
    assert pkg_config, "pkg-config is needed on PATH"

    logs = source_root.parent.parent / "build/test-logs"
    logs.mkdir(parents=True, exist_ok=True)
    work = pathlib.Path(tempfile.mkdtemp(prefix="sdl3-consumer-", dir=logs))
    outcomes = []
    dummy = dict(os.environ, SDL_VIDEO_DRIVER="dummy", SDL_AUDIO_DRIVER="dummy")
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

    def check_loaded(text, what):
        loaded = [line.split(" ", 1)[1] for line in text.splitlines()
                  if line.startswith("loaded ")]
        assert any(pathlib.Path(p).name.startswith("libSDL3.") for p in loaded), (
            f"{what}: libSDL3 is not mapped")
        for path in loaded:
            if pathlib.Path(path).name.startswith(CATALOG_LIBRARIES):
                assert any(path.startswith(d + "/") or
                           pathlib.Path(path).resolve().is_relative_to(source_root)
                           for d in catalog_libdirs), (
                    f"{what}: {path} is not a catalog library")
        return loaded

    def check_report(text, what):
        assert f"SDL3 (linked) {version}" in text, f"{what}: not SDL3 {version}"
        drivers = re.findall(r"^video-driver (\S+)$", text, re.M)
        for driver in ("x11", "offscreen", "dummy"):
            assert driver in drivers, f"{what}: no {driver} video driver in {drivers}"
        drivers = re.findall(r"^audio-driver (\S+)$", text, re.M)
        for driver in ("alsa", "disk", "dummy"):
            assert driver in drivers, f"{what}: no {driver} audio driver in {drivers}"
        assert "0 failure(s)" in text, f"{what}: a check failed"

    # 1. pkg-config answers from catalog `.pc` files alone, with this
    #    install's version and paths inside catalog builds.
    pc_env = dict(os.environ, PKG_CONFIG_PATH="",
                  PKG_CONFIG_LIBDIR=os.pathsep.join(catalog_pkgconfig))
    code, text = run([pkg_config, "--modversion", "sdl3"], "pkg-config-modversion",
                     pc_env)
    assert code == 0 and text.strip() == version, text
    code, flags = run([pkg_config, "--cflags", "--libs", "sdl3"], "pkg-config-flags",
                      pc_env)
    assert code == 0, flags
    paths = [flag[2:] for flag in flags.split() if flag.startswith(("-I", "-L"))]
    assert paths, flags
    for path in paths:
        assert pathlib.Path(path).resolve().is_relative_to(source_root), (
            f"pkg-config sdl3 names {path}, outside the catalog's builds")

    # 2. By hand, with those flags, on the dummy drivers.
    binary = work / "sdl3_consumer"
    rpaths = [f"-Wl,-rpath,{d}" for d in catalog_libdirs]
    command = [str(compiler), "-std=gnu11", str(here / "sdl3_consumer.c"),
               "-o", str(binary), *flags.split(), *rpaths]
    code, text = run(command, "compile-positive")
    assert code == 0, f"the consumer did not compile and link:\n{text}"
    code, text = run([str(binary)], "execute-dummy", dummy)
    print(text)
    assert code == 0, "the consumer's checks failed; see the log above"
    check_report(text, "dummy drivers")
    assert "video driver dummy, audio driver dummy" in text, text
    loaded_dummy = check_loaded(text, "dummy drivers")

    # libSDL3's own DT_NEEDED entries resolve into catalog installs.
    code, ldd = run(["ldd", str(library)], "ldd-libSDL3")
    assert code == 0, ldd
    needed = {}
    for line in ldd.splitlines():
        match = re.match(r"\s*(\S+) => (\S+)", line)
        if match:
            needed[match.group(1)] = match.group(2)
    for soname in ("libX11.so.6", "libXext.so.6", "libXrandr.so.2",
                   "libasound.so.2", "libusb-1.0.so.0"):
        assert soname in needed, f"libSDL3 does not link {soname}: {sorted(needed)}"
    for soname, path in needed.items():
        if soname.startswith(CATALOG_LIBRARIES):
            assert any(path.startswith(d + "/") for d in catalog_libdirs), (
                f"libSDL3's {soname} resolves to {path}, outside the catalog")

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
            x_env = dict(os.environ, DISPLAY=f":{display}", SDL_VIDEO_DRIVER="x11",
                         SDL_AUDIO_DRIVER="dummy",
                         LD_LIBRARY_PATH=os.pathsep.join(catalog_libdirs))
            code, text = run([str(binary), "gl"], "execute-x11", x_env)
            print(text)
            assert code == 0, "the consumer's checks failed on X11; see above"
            check_report(text, "X11 driver")
            assert "video driver x11, audio driver dummy" in text, text
            loaded_x11 = check_loaded(text, "X11 driver")
            names = [pathlib.Path(p).name for p in loaded_x11]
            assert any(n.startswith("libGL.") for n in names), (
                "SDL did not load libGL on X11")
            x11 = {"status": "ran", "display": display, "loaded": loaded_x11}
        finally:
            server.terminate()
            server.wait(timeout=30)

    # 4. Through CMake's config package, with this install as the only prefix.
    project = work / "find-sdl3"
    project.mkdir()
    (project / "CMakeLists.txt").write_text(
        CMAKE_PROJECT % (here / "sdl3_consumer.c"), encoding="utf-8")
    configure = [str(cmake), "-S", str(project), "-B", str(project / "build"),
                 "-G", "Ninja", f"-DCMAKE_C_COMPILER={compiler}",
                 f"-DCMAKE_PREFIX_PATH={prefix}",
                 f"-DCMAKE_IGNORE_PREFIX_PATH={HOST_PREFIXES}"]
    if ninja:
        configure.append(f"-DCMAKE_MAKE_PROGRAM={ninja}")
    code, text = run(configure, "cmake-find-sdl3")
    assert code == 0, f"find_package(SDL3) failed:\n{text}"
    sdl3_dir = re.search(r"-- SDL3_DIR=(\S+)", text).group(1)
    assert pathlib.Path(sdl3_dir).resolve().is_relative_to(recipe), sdl3_dir
    code, text = run([str(cmake), "--build", str(project / "build")], "cmake-build")
    assert code == 0, f"the find_package(SDL3) consumer did not build:\n{text}"
    cmake_binary = project / "build/sdl3_find_consumer"
    code, text = run([str(cmake_binary)], "cmake-execute", dummy)
    assert code == 0, text
    check_report(text, "CMake consumer")
    check_loaded(text, "CMake consumer")

    # 5. Negative controls: hold back a produced input; the same steps fail.
    held = header.with_name(header.name + ".control-held")
    assert not held.exists()
    header.rename(held)
    try:
        control = [str(work / "missing-header") if arg == str(binary) else arg
                   for arg in command]
        code, text = run(control, "missing-header")
        assert code != 0 and "SDL.h" in text, (
            "with SDL3/SDL.h held back the compile found another SDL3")
    finally:
        held.rename(header)
    sdl3_files = [path for path in recipe.glob("**/libSDL3.so*")
                  if path.is_file() or path.is_symlink()]
    held_files = []
    try:
        for path in sdl3_files:
            target = path.with_name(path.name + ".control-held")
            assert not target.exists()
            path.rename(target)
            held_files.append((target, path))
        code, text = run([str(binary)], "missing-library", dummy)
        assert code != 0 and "libSDL3" in text, (
            "with libSDL3 held back the program found another SDL3")
    finally:
        for target, path in held_files:
            target.rename(path)
    assert binary.is_file() and library.exists()
    code, text = run([pkg_config, "--exists", "--print-errors", "sdl3"],
                     "pkg-config-without-catalog",
                     dict(os.environ, PKG_CONFIG_PATH=""))
    assert code != 0, "without the catalog's .pc files pkg-config found an sdl3"
    unprefixed = [arg for arg in configure if not arg.startswith("-DCMAKE_PREFIX_PATH=")]
    unprefixed[unprefixed.index(str(project / "build"))] = str(project / "build-unprefixed")
    code, text = run(unprefixed, "cmake-without-prefix")
    assert code != 0 and "SDL3" in text, (
        "without the catalog prefix find_package(SDL3) found another SDL3")

    receipt = {
        "compiler": str(compiler), "compilerSha256": digest(compiler),
        "cmake": str(cmake),
        "consumerSourceSha256": digest(here / "sdl3_consumer.c"),
        "recipeSha256": digest(recipe / "repro.nim"),
        "libSDL3Sha256": digest(library),
        "configureProbes": probes,
        "libSDL3Needed": needed,
        "pkgConfigFlags": flags.split(),
        "loadedOnDummyDrivers": loaded_dummy,
        "x11": x11,
        "sdl3Dir": sdl3_dir,
        "catalogLibraryDirs": catalog_libdirs,
        "binarySha256": digest(binary),
        "commands": outcomes,
    }
    (work / "qualification.json").write_text(
        json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print(work / "qualification.json")


if __name__ == "__main__":
    sys.exit(main())
