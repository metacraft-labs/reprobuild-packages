## Fixture for `scripts/test_check_catalog.py`, not a catalog package.
##
## The recipe writes the entry script itself, with a `#!` line that starts
## Python directly. The catalog lint must reject it.

import repro_project_dsl

package writtenEntrySource:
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
      shell "printf '#!/usr/bin/env python3\\nimport demo.cli\\ndemo.cli.main()\\n' > $out/bin/demo"
      shell "chmod 755 $out/bin/demo"

  runtimeDeps:
    "python3 >=3.11"
