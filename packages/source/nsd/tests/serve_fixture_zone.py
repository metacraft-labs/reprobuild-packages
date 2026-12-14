"""Serve a fixture zone with the built NSD and query it with the built q.

Build both recipes first, from the repository root. nsd takes OpenSSL from
the catalog's openssl recipe, and the engine wants the zlib and openssl
recipes' artefacts in place before it, so they are built first:

    repro build packages/source/zlib --tool-provisioning=path \
        --tool-provisioning-for zig=tarball --daemon=off
    repro build packages/source/openssl --tool-provisioning=path \
        --tool-provisioning-for zig=tarball \
        --tool-provisioning-for zlib=nix --daemon=off
    repro build packages/source/nsd --tool-provisioning=path \
        --tool-provisioning-for openssl=from-source --daemon=off
    repro build packages/source/q-dns --tool-provisioning=path \
        --tool-provisioning-for go=tarball --daemon=off

then run `python3 packages/source/nsd/tests/serve_fixture_zone.py`.

The script writes an NSD configuration and the zone `example.test` into a
fresh temporary directory, validates them with the built `nsd-checkconf` and
`nsd-checkzone`, starts the built `nsd` in the foreground on 127.0.0.1 at an
unprivileged port (15353 unless `--port` says otherwise), and asks the built
`q` for `www.example.test` over UDP and over TCP. Each answer must be the
fixture's address and nothing else. Nothing runs as root: NSD gets no chroot,
no user switch and no zone database file, and every file it writes stays in
the temporary directory, which is removed afterwards.
"""

import argparse
import os
import pathlib
import signal
import socket
import struct
import subprocess
import sys
import tempfile
import time

ZONE = "example.test"
ANSWER = "192.0.2.10"

ZONE_FILE = """$ORIGIN example.test.
$TTL 300
@       IN SOA ns1.example.test. hostmaster.example.test. (
                2026121001 ; serial
                3600       ; refresh
                900        ; retry
                604800     ; expire
                300 )      ; negative-caching TTL
        IN NS  ns1.example.test.
ns1     IN A   192.0.2.1
www     IN A   192.0.2.10
"""

CONF = """server:
    ip-address: 127.0.0.1
    port: {port}
    do-ip4: yes
    do-ip6: no
    server-count: 1
    username: ""
    chroot: ""
    zonesdir: "{work}"
    database: ""
    zonelistfile: "{work}/zone.list"
    xfrdfile: "{work}/xfrd.state"
    xfrdir: "{work}/xfr"
    pidfile: "{work}/nsd.pid"
    logfile: "{work}/nsd.log"
    cookie-secret-file: "{work}/cookiesecrets.txt"
    verbosity: 1

remote-control:
    control-enable: no

zone:
    name: "example.test"
    zonefile: "example.test.zone"
"""


def query_packet(name: str, ident: int = 0x5151) -> bytes:
    """A plain A query for `name`, recursion not desired."""
    header = struct.pack("!HHHHHH", ident, 0, 1, 0, 0, 0)
    labels = b"".join(bytes([len(part)]) + part.encode("ascii")
                      for part in name.rstrip(".").split("."))
    return header + labels + b"\x00" + struct.pack("!HH", 1, 1)


def answers(port: int) -> bool:
    """True once the server on `port` answers a UDP query with NOERROR."""
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.settimeout(0.5)
        try:
            sock.sendto(query_packet("www." + ZONE), ("127.0.0.1", port))
            reply, _ = sock.recvfrom(4096)
        except OSError:
            return False
    flags, ancount = struct.unpack("!H", reply[2:4])[0], struct.unpack("!H", reply[6:8])[0]
    return (flags & 0x8000) != 0 and (flags & 0x000F) == 0 and ancount >= 1


def run(argv, log: pathlib.Path, env=None) -> str:
    result = subprocess.run(argv, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            timeout=60, check=False, env=env)
    text = result.stdout.decode("utf-8", errors="replace")
    log.write_text(text, encoding="utf-8")
    print(f"$ {' '.join(map(str, argv))}\n{text.rstrip()}")
    if result.returncode != 0:
        raise SystemExit(f"{argv[0]} exited {result.returncode}")
    return text


def main() -> int:
    repo = pathlib.Path(__file__).resolve().parents[4]
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--nsd-prefix", type=pathlib.Path,
                        default=repo / "packages/source/nsd/.repro/output/install/usr")
    parser.add_argument("--q", type=pathlib.Path,
                        default=repo / "packages/source/q-dns/.repro/output/q/q")
    parser.add_argument("--port", type=int, default=15353)
    args = parser.parse_args()

    sbin = args.nsd_prefix / "sbin"
    nsd, checkconf, checkzone = (sbin / "nsd", sbin / "nsd-checkconf",
                                 sbin / "nsd-checkzone")
    for program in (nsd, checkconf, checkzone, args.q):
        if not os.access(program, os.X_OK):
            raise SystemExit(f"{program} is missing; build the recipes first")

    with tempfile.TemporaryDirectory(prefix="nsd-fixture-") as tmp:
        work = pathlib.Path(tmp)
        (work / "xfr").mkdir()
        zone = work / "example.test.zone"
        zone.write_text(ZONE_FILE, encoding="ascii")
        conf = work / "nsd.conf"
        conf.write_text(CONF.format(port=args.port, work=work), encoding="ascii")

        run([checkconf, conf], work / "checkconf.log")
        run([checkzone, ZONE, zone], work / "checkzone.log")

        server_log = (work / "nsd.stdout").open("wb")
        server = subprocess.Popen([nsd, "-d", "-c", conf], stdout=server_log,
                                  stderr=subprocess.STDOUT)
        try:
            deadline = time.monotonic() + 15
            while not answers(args.port):
                if server.poll() is not None or time.monotonic() > deadline:
                    server_log.flush()
                    print((work / "nsd.stdout").read_text(errors="replace"))
                    raise SystemExit("nsd did not start answering")
                time.sleep(0.2)

            # q reads defaults from ~/.qrc; an empty HOME keeps the caller's
            # out of the run.
            home = work / "home"
            home.mkdir()
            env = dict(os.environ, HOME=str(home))
            # q names plain DNS over UDP `plain`; it has no `udp` scheme.
            for transport, scheme in (("UDP", "plain"), ("TCP", "tcp")):
                text = run([args.q, f"@{scheme}://127.0.0.1:{args.port}",
                            "www." + ZONE, "A", "--short", "--timeout=3s"],
                           work / f"q-{scheme}.log", env=env)
                if text.split() != [ANSWER]:
                    raise SystemExit(f"q over {transport} did not return {ANSWER}")
        finally:
            server.send_signal(signal.SIGTERM)
            try:
                server.wait(timeout=10)
            except subprocess.TimeoutExpired:
                server.kill()
                server.wait()
            server_log.close()
    print(f"OK: nsd served {ZONE} on 127.0.0.1:{args.port}; q got {ANSWER} over UDP and TCP")
    return 0


if __name__ == "__main__":
    sys.exit(main())
