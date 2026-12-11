## Fixture for `scripts/test_check_catalog.py`, not a catalog package.
##
## Upstream's entry script is a Python script that starts with
## `#!/usr/bin/env python3`, as ddgr's and tremc's are. Copied into bin/ as
## is, it runs without -P, without PYTHONSAFEPATH and with the caller's
## whole PYTHONPATH. The catalog lint must reject the copy.

import repro_project_dsl

package unwrappedEntrySource:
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
      shell "mkdir -p $out/bin $out/share/man/man1"
      shell "cp $extracted/demo $out/bin/demo && chmod 755 $out/bin/demo"
      shell "cp $extracted/demo.1 $out/share/man/man1/demo.1"

  runtimeDeps:
    "python3 >=3.8"
