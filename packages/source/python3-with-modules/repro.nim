## Source-built Python environment for build-time code generators.
##
## Mesa requires Mako during configuration and code generation. The recipe
## copies the completed source CPython prefix and adds pinned Mako and
## MarkupSafe source trees without relying on pip, wheels, or Nix packages.

import std/os

import repro_project_dsl

import ../python_module_root_guard
import ../source_recipe_paths

const ModuleRootScript =
  "set -- \"$out\"/lib/python[0-9]*; " &
  "if [ \"$#\" -ne 1 ] || [ ! -d \"$1\" ]; then " &
  "printf '%s\\n' 'expected one Python standard-library directory' >&2; exit 1; fi; " &
  "MODULE_ROOT=\"$1/site-packages\"; "

package python3WithModulesSource:
  versions:
    "1.3.12":
      sourceRevision = "1.3.12"
      sourceUrl = "https://files.pythonhosted.org/packages/00/62/791b31e69ae182791ec67f04850f2f062716bbd205483d63a215f3e062d3/mako-1.3.12.tar.gz"
      sourceRepository = "https://github.com/sqlalchemy/mako"

  fetch:
    url: "https://files.pythonhosted.org/packages/00/62/791b31e69ae182791ec67f04850f2f062716bbd205483d63a215f3e062d3/mako-1.3.12.tar.gz"
    sha256: "9f778e93289bd410bb35daadeb4fc66d95a746f0b75777b942088b7fd7af550a"
    extractStrip: 1

  nativeBuildDeps:
    "python-markupsafe"
    "python-jinja2"
    "python-packaging"
    "python-setuptools"
    "python-markdown"
    "sh"
    "mkdir"
    "find"
    "rm"
    "cp"
    "chmod"
    "ln"
    "readlink"

  buildDeps:
    "python3 >=3.8"

  executable `python3-with-modules`:
    build:
      let pythonPrefix = sourcePackageInstallPath("python3", "usr")
      shell "PYTHON_PREFIX=" & quoteShell(pythonPrefix) & "; " &
        "test -x \"$PYTHON_PREFIX/bin/python3\" || { " &
        "printf '%s\\n' 'source Python interpreter missing' >&2; exit 1; }; " &
        "mkdir -p \"$out\"; " &
        "find \"$out\" -mindepth 1 -maxdepth 1 ! -name .stamps -exec rm -rf -- {} +; " &
        "cp -a \"$PYTHON_PREFIX\"/. \"$out/\"; chmod -R u+w \"$out\""
      # Inspect the copied layout: neither a bootstrap nor a HOST interpreter
      # can choose the ABI of this environment, especially in a cross build.
      shell ModuleRootScript & "mkdir -p \"$MODULE_ROOT\"; " &
        "cp -a \"$extracted/mako\" \"$MODULE_ROOT/\"; " &
        pythonModuleRootCopy("python-markupsafe", "markupsafe", "$MODULE_ROOT",
          "python3-with-modules") & "; " &
        pythonModuleRootCopy("python-packaging", "packaging", "$MODULE_ROOT",
          "python3-with-modules")
      shell ModuleRootScript &
        pythonModuleRootCopy("python-jinja2", "jinja2", "$MODULE_ROOT",
          "python3-with-modules")
      shell ModuleRootScript &
        pythonModuleRootCopy("python-setuptools", "setuptools",
          "$MODULE_ROOT", "python3-with-modules") & "; " &
        pythonModuleRootCopy("python-setuptools", "_distutils_hack",
          "$MODULE_ROOT", "python3-with-modules") & "; " &
        pythonModuleRootCopy("python-setuptools", "pkg_resources",
          "$MODULE_ROOT", "python3-with-modules") & "; " &
        pythonModuleRootCopy("python-setuptools", "distutils-precedence.pth",
          "$MODULE_ROOT", "python3-with-modules") & "; " &
        pythonModuleRootCopy("python-markdown", "markdown", "$MODULE_ROOT",
          "python3-with-modules")
      shell "ln -sf python3 \"$out/bin/python3-with-modules\""

  runtimeDeps:
    discard
