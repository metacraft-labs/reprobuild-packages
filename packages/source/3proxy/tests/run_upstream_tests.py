"""Run 3proxy's own regression suite against the staged build.

Build the source recipe first. The release ships upstream's suite
(`tests/run.py`, `tests/harness.py` and one module per case under
`tests/cases/`), and Nixpkgs runs it as its check phase. This script runs
it from the fetched source tree against the daemon this recipe staged, and
prints every check:

    python3 packages/source/3proxy/tests/run_upstream_tests.py

The suite starts the daemon on loopback addresses with throw-away
configurations in a temporary directory under $TMPDIR, and removes it
afterwards. Cases for modules this build leaves out skip, as does the `ssl`
case when no `openssl` command is on PATH to make its certificates.

The suite runs unprivileged, as it does in Nixpkgs' build sandbox. Started
as root, this script runs it as uid and gid 65534 (`nobody`). The one
privileged part, the NAT redirect rule of the `transparent` case, then
skips and leaves the host's packet filter alone. The fetched sources, the
staged tree and $TMPDIR must be reachable by that user.

An optional argument names another 3proxy binary to test. The exit status
is the suite's: 0 when every check passed.
"""

import os
import pathlib
import shutil
import signal
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
INSTALLED = ROOT / ".repro/output/install/usr/bin/3proxy"
RUNNER = ROOT / "src/tests/run.py"
UNPRIVILEGED = 65534
TIMEOUT = 1200  # seconds; the whole suite takes about two minutes


def reachable(paths, credentials):
    """Whether the user the suite runs as can read each path."""
    probe = ("import os, sys; "
             "sys.exit(0 if all(os.access(p, os.R_OK) for p in sys.argv[1:]) else 1)")
    return subprocess.run([sys.executable, "-I", "-c", probe, *map(str, paths)],
                          **credentials).returncode == 0


def main(argv):
    binary = pathlib.Path(argv[1]).resolve() if len(argv) > 1 else INSTALLED
    for path in (binary, RUNNER):
        if not path.is_file():
            print(f"missing {path}: build the source recipe first", file=sys.stderr)
            return 2

    workdir = tempfile.mkdtemp(prefix="3proxy-upstream-tests.")
    credentials = {}
    if os.geteuid() == 0:
        credentials = {"user": UNPRIVILEGED, "group": UNPRIVILEGED, "extra_groups": []}
        os.chown(workdir, UNPRIVILEGED, UNPRIVILEGED)
    try:
        if credentials and not reachable([binary, RUNNER, workdir], credentials):
            print(f"uid {UNPRIVILEGED} cannot reach {binary}, {RUNNER} or {workdir}; "
                  "point TMPDIR at a directory it can use", file=sys.stderr)
            return 2
        if credentials:
            print(f"started as root: running the suite as uid {UNPRIVILEGED}", flush=True)
        env = dict(os.environ, TMPDIR=workdir, HOME=workdir)
        suite = subprocess.Popen([sys.executable, "-I", "-B", str(RUNNER), "-v",
                                  "--bin", str(binary)],
                                 cwd=workdir, env=env, start_new_session=True,
                                 **credentials)
        try:
            return suite.wait(timeout=TIMEOUT)
        except subprocess.TimeoutExpired:
            print(f"the suite did not finish in {TIMEOUT} s", file=sys.stderr)
            return 1
        finally:
            # The daemons the suite started share its process group.
            try:
                os.killpg(suite.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
    finally:
        shutil.rmtree(workdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
