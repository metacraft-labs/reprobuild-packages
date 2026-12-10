## `ranger` from source: the console file manager with VI key bindings, and
## `rifle`, its file opener.
##
## Upstream: https://github.com/ranger/ranger. Pure Python with no required
## third-party modules; it needs an interpreter with `curses`, which the
## catalog's `python3` provides. Installation copies the `ranger` package
## into the prefix and writes relocatable launchers, the way the `meson`
## recipe installs `mesonbuild`: no packaging frontend runs (ranger's
## `setup.py` imports `distutils`, which Python 3.12 removed).
##
## ## What the version pins
##
## 1.9.4, upstream's latest release, from its PyPI sdist (project
## `ranger-fm`). The SHA-256 is the one PyPI publishes for the file, and it
## matched the bytes downloaded on 2026-12-10. Nixpkgs currently tracks an
## unreleased snapshot (`1.9.4-unstable-2026-11-26`); Spack's
## `py-ranger-fm` stops at 1.9.3, which needs Python <=3.12 (1.9.4 dropped
## `imghdr`). Built in the cloud sandbox (V2): a path-mode `repro build` on
## 2026-12-10; `ranger --version` reports 1.9.4 and `rifle --help` runs.
##
## ## The launchers
##
## `bin/ranger` runs upstream's own launcher script (the sdist's
## `build_scripts/ranger`) with `python3 -O`, as upstream's shebang does:
## ranger reads `__debug__` to decide whether `--debug` behaviour is on.
## `bin/rifle` runs `ranger.ext.rifle` as a module, so it finds its default
## `rifle.conf` inside the installed package.
##
## ## Options
##
## Nixpkgs exposes `imagePreviewSupport` (Pillow), `sixelPreviewSupport`
## (ImageMagick on the wrapper path), `neoVimSupport` (pynvim, which no ranger
## release imports), `improvedEncodingDetection` (chardet) and
## `rightToLeftTextSupport` (python-bidi). Each only adds an optional module
## or program ranger looks for at run time, so `RangerOptions` maps them to
## extra runtime dependencies (`rangerRuntimeDeps`). The defaults here are
## all off: Pillow, chardet and python-bidi are not catalog packages yet, and
## ranger works without them (w3m/kitty/sixel image previews and encoding
## guessing are what is lost).
##
## ## What is installed
##
## `bin/ranger`, `bin/rifle`, the `ranger` package under `share/ranger`,
## `ranger.1` and `rifle.1`, `ranger.desktop`, and the example configuration
## under `share/doc/ranger` (upstream's `data_files`).

import repro_project_dsl

const
  RangerVersion* = "1.9.4"
  RangerSourceUrl* =
    "https://files.pythonhosted.org/packages/source/r/ranger-fm/ranger_fm-" &
    RangerVersion & ".tar.gz"
  RangerSourceSha256* =
    "bee308b636137b9135111fc795a57cdbb95257f2670101042ac3d7747dec32c8"

type
  RangerOptions* = object
    imagePreview*: bool              ## Nixpkgs `imagePreviewSupport`
    sixelPreview*: bool              ## Nixpkgs `sixelPreviewSupport`
    improvedEncodingDetection*: bool ## Nixpkgs `improvedEncodingDetection`
    rightToLeftText*: bool           ## Nixpkgs `rightToLeftTextSupport`

const DefaultRangerOptions* = RangerOptions()

proc rangerRuntimeDeps*(opts: RangerOptions): seq[string] =
  ## What ranger needs at run time: the interpreter, the pager it opens text
  ## in by default, and the optional modules and programs `opts` asks for.
  result = @["python3 >=3.8", "less"]
  if opts.imagePreview: result.add("python-pillow")
  if opts.sixelPreview: result.add("imagemagick")
  if opts.improvedEncodingDetection: result.add("python-chardet")
  if opts.rightToLeftText: result.add("python-bidi")

package rangerSource:
  versions:
    "1.9.4":
      sourceRevision = "v" & RangerVersion
      sourceUrl = RangerSourceUrl
      sourceRepository = "https://github.com/ranger/ranger"

  fetch:
    url: RangerSourceUrl
    sha256: RangerSourceSha256
    # The sdist's single top directory is `ranger_fm-1.9.4/`.
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    "cp"
    "chmod"

  executable ranger:
    build:
      shell "mkdir -p $out/bin $out/share/ranger $out/share/man/man1 " &
        "$out/share/applications $out/share/doc/ranger"
      shell "cp -r $extracted/ranger $out/share/ranger/"
      shell "cp $extracted/build_scripts/ranger $out/share/ranger/ranger-main.py"
      # Upstream's install_lib marks the preview script executable.
      shell "chmod 0755 $out/share/ranger/ranger/data/scope.sh"
      shell "cp $extracted/doc/ranger.1 $extracted/doc/rifle.1 $out/share/man/man1/"
      shell "cp $extracted/doc/ranger.desktop $out/share/applications/"
      shell "cp -r $extracted/doc/config $extracted/examples $extracted/doc/tools " &
        "$out/share/doc/ranger/"
      shell "printf '#!/bin/sh\\nRANGER_BIN_DIR=${0%%/*}\\n" &
        "[ \"$RANGER_BIN_DIR\" = \"$0\" ] && RANGER_BIN_DIR=.\\n" &
        "RANGER_ROOT=$(CDPATH= cd -- \"$RANGER_BIN_DIR/../share/ranger\" && pwd)\\n" &
        "exec python3 -O \"$RANGER_ROOT/ranger-main.py\" \"$@\"\\n' > $out/bin/ranger"
      shell "printf '#!/bin/sh\\nRANGER_BIN_DIR=${0%%/*}\\n" &
        "[ \"$RANGER_BIN_DIR\" = \"$0\" ] && RANGER_BIN_DIR=.\\n" &
        "RANGER_ROOT=$(CDPATH= cd -- \"$RANGER_BIN_DIR/../share/ranger\" && pwd)\\n" &
        "PYTHONPATH=\"$RANGER_ROOT${PYTHONPATH:+:$PYTHONPATH}\" " &
        "exec python3 -m ranger.ext.rifle \"$@\"\\n' > $out/bin/rifle"
      shell "chmod +x $out/bin/ranger $out/bin/rifle"

  runtimeDeps:
    # `rangerRuntimeDeps(DefaultRangerOptions)`; the test keeps them equal.
    "python3 >=3.8"
    "less"
