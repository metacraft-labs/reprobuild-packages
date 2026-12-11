## Fixture for `scripts/test_check_catalog.py`, not a catalog package.
##
## Upstream's entry script installed with the standard launcher
## (packages/source/python_entry_launcher.nim), for a command and for a
## tool that runs hooks. Other files go to share/, and a Python build step
## is not an entry point. The catalog lint must accept the recipe.

import repro_project_dsl

import ../../../../packages/source/python_entry_launcher

package wrappedEntrySource:
  versions:
    "1.0.0":
      sourceRevision = "1.0.0"

  nativeBuildDeps:
    "python3 >=3.11"
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable demo:
    build:
      shell "python3 $extracted/tools/generate.py $extracted/demo.in > $extracted/demo"
      shell installPythonEntry("$extracted/demo", "demo")
      shell installPythonEntry("$extracted/demo-hooks", "demo-hooks", hooks = true)
      shell "mkdir -p $out/share/man/man1 && cp $extracted/demo.1 $out/share/man/man1/demo.1"

  runtimeDeps:
    "python3 >=3.11"
