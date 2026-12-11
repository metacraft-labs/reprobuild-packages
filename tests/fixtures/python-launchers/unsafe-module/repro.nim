## Fixture for `scripts/test_check_catalog.py`, not a catalog package.
##
## Its launcher runs `python3 -m`, which, like `-c`, puts the directory the
## command is started from first on `sys.path`, so a module planted there
## shadows the standard library's and the application's own. The catalog
## lint must reject it.

import std/os

import repro_project_dsl

func demoLauncher(module: string): string =
  ## The `sh` launcher, one string per line as the catalog's launchers are
  ## written.
  "#!/bin/sh\n" &
    "DEMO_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/demo\" && pwd)\n" &
    "PYTHONPATH=\"$DEMO_ROOT${PYTHONPATH:+:$PYTHONPATH}\"\n" &
    "export PYTHONPATH\n" &
    "exec python3 -m " & module & " \"$@\"\n"

package unsafeModuleSource:
  versions:
    "1.0.0":
      sourceRevision = "1.0.0"

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable demo:
    build:
      shell "mkdir -p $out/bin $out/share/demo && cp -a $extracted/demo $out/share/demo/"
      shell "printf '%s' " & quoteShell(demoLauncher("demo")) & " > $out/bin/demo"
      shell "chmod +x $out/bin/demo"

  runtimeDeps:
    "python3 >=3.11"
