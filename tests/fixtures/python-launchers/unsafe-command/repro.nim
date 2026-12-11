## Fixture for `scripts/test_check_catalog.py`, not a catalog package.
##
## Its launcher runs `python3 -c` without `-P`, so Python puts the directory
## the command is started from first on `sys.path`: a `random.py` or
## `tempfile.py` there is imported, and runs, before the standard library's.
## The catalog lint must reject it.

import repro_project_dsl

package unsafeCommandSource:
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
      shell "printf '#!/bin/sh\\nprefix=$(CDPATH= cd -- \"$(dirname -- \"$0\")/..\" && pwd)\\n" &
        "PYTHONPATH=\"$prefix/share/demo${PYTHONPATH:+:$PYTHONPATH}\" " &
        "exec python3 -s -c \"import sys, demo.cli; sys.exit(demo.cli.main())\" \"$@\"\\n' > $out/bin/demo"
      shell "chmod +x $out/bin/demo"

  runtimeDeps:
    "python3 >=3.11"
