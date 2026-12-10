"""Exercise the built tinyproxy against CVE-2026-3945 and CVE-2026-125371.

Build the source recipe first. This check starts the installed daemon on
loopback with throw-away configurations and a local upstream server, and
requires that:

* a well-formed chunked request body is relayed, before and after the
  rejected requests below (control);
* a negative chunk size, one that overflows `long` and the first size
  above upstream's bound (0x10000000) each get the client connection
  closed promptly, instead of a worker left reading a body that never ends
  (CVE-2026-3945);
* `Allow calhost` does not admit a client whose address resolves back to
  `localhost`: hostname entries match whole names, not trailing characters
  (CVE-2026-125371). This part needs 127.0.0.1 to resolve back to
  `localhost` (an /etc/hosts entry); where it does not, the check fails
  and says so.

An optional argument names another tinyproxy binary to check. Logs are kept
when a check fails.
"""

import pathlib
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
INSTALLED = ROOT / ".repro/output/install/usr/bin/tinyproxy"
# How long a rejected request may take to have its connection closed. An
# unfixed build keeps it open until the configured Timeout (30 s here).
PROMPT = 5.0
REJECTED_CHUNK_SIZES = [b"-3", b"7fffffffffffffff", b"10000000"]


def free_port():
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        return probe.getsockname()[1]


class Upstream(threading.Thread):
    """Answers each request with 200 once it has read the request head and,
    for a chunked body, the terminating chunk. Records each body it read."""

    def __init__(self):
        super().__init__(daemon=True)
        self.listener = socket.socket()
        self.listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self.listener.bind(("127.0.0.1", 0))
        self.listener.listen(16)
        self.port = self.listener.getsockname()[1]
        self.bodies = []

    def run(self):
        while True:
            try:
                conn, _ = self.listener.accept()
            except OSError:
                return
            threading.Thread(target=self.serve, args=(conn,), daemon=True).start()

    def serve(self, conn):
        with conn:
            conn.settimeout(10)
            data = b""
            try:
                while b"\r\n\r\n" not in data:
                    chunk = conn.recv(4096)
                    if not chunk:
                        return
                    data += chunk
                head, _, body = data.partition(b"\r\n\r\n")
                if b"chunked" in head.lower():
                    while not body.endswith(b"0\r\n\r\n"):
                        chunk = conn.recv(4096)
                        if not chunk:
                            return
                        body += chunk
                self.bodies.append(body)
                conn.sendall(b"HTTP/1.1 200 OK\r\nContent-Length: 2\r\n"
                             b"Connection: close\r\n\r\nok")
            except OSError:
                return


class Proxy:
    """One tinyproxy daemon on loopback with a single `Allow` entry."""

    def __init__(self, binary, work, allow):
        self.port = free_port()
        self.log = work / f"tinyproxy-{self.port}.log"
        conf = work / f"tinyproxy-{self.port}.conf"
        conf.write_text("\n".join([
            f"Port {self.port}",
            "Listen 127.0.0.1",
            "Timeout 30",
            "LogLevel Info",
            f"Allow {allow}",
            "",
        ]), encoding="utf-8")
        with self.log.open("wb") as stream:
            self.process = subprocess.Popen(
                [str(binary), "-d", "-c", str(conf)],
                stdout=stream, stderr=subprocess.STDOUT)
        deadline = time.monotonic() + 10
        while True:
            try:
                socket.create_connection(("127.0.0.1", self.port), timeout=1).close()
                return
            except OSError:
                if self.process.poll() is not None:
                    raise AssertionError(f"tinyproxy exited; see {self.log}")
                if time.monotonic() > deadline:
                    raise AssertionError(f"tinyproxy did not listen; see {self.log}")
                time.sleep(0.1)

    def stop(self):
        self.process.terminate()
        try:
            self.process.wait(10)
        except subprocess.TimeoutExpired:
            self.process.kill()
            self.process.wait(10)


def exchange(port, payload, wait):
    """Sends `payload` to the proxy and reads until the proxy closes the
    connection or `wait` seconds pass. Returns (closed, bytes received)."""
    received = b""
    with socket.create_connection(("127.0.0.1", port), timeout=wait) as conn:
        conn.sendall(payload)
        deadline = time.monotonic() + wait
        while True:
            left = deadline - time.monotonic()
            if left <= 0:
                return False, received
            conn.settimeout(left)
            try:
                chunk = conn.recv(4096)
            except socket.timeout:
                return False, received
            except ConnectionResetError:
                return True, received
            if not chunk:
                return True, received
            received += chunk


def chunked_post(upstream, size_line, rest=b""):
    head = (f"POST http://127.0.0.1:{upstream}/ HTTP/1.1\r\n"
            f"Host: 127.0.0.1:{upstream}\r\n"
            "Transfer-Encoding: chunked\r\n"
            "Connection: close\r\n\r\n")
    return head.encode() + size_line + b"\r\n" + rest


def status_line(received):
    return received.split(b"\r\n", 1)[0].decode("latin-1")


def check_relays_chunked_body(proxy, upstream, when):
    closed, received = exchange(
        proxy.port, chunked_post(upstream.port, b"5", b"hello\r\n0\r\n\r\n"), 15)
    line = status_line(received)
    assert closed and line.startswith("HTTP/1.") and " 200 " in line, (
        f"control ({when}): a well-formed chunked request was not relayed: "
        f"{line!r}")
    assert any(b"hello" in body for body in upstream.bodies), (
        f"control ({when}): the upstream server did not receive the body")


def check_chunk_size_bound(binary, work, upstream):
    proxy = Proxy(binary, work, "127.0.0.1")
    try:
        check_relays_chunked_body(proxy, upstream, "before")
        for size in REJECTED_CHUNK_SIZES:
            started = time.monotonic()
            closed, received = exchange(
                proxy.port, chunked_post(upstream.port, size), PROMPT)
            assert closed, (
                f"CVE-2026-3945: chunk size {size.decode()} left the client "
                f"connection open for {PROMPT:.0f} s")
            assert " 200 " not in status_line(received), (
                f"CVE-2026-3945: chunk size {size.decode()} was relayed")
            print(f"ok: chunk size {size.decode()} closed after "
                  f"{time.monotonic() - started:.2f} s")
        check_relays_chunked_body(proxy, upstream, "after")
    finally:
        proxy.stop()


def check_hostname_acl(binary, work, upstream):
    name = socket.getnameinfo(("127.0.0.1", 0), 0)[0]
    assert name == "localhost", (
        "CVE-2026-125371 cannot be exercised here: 127.0.0.1 resolves back "
        f"to {name!r}, not 'localhost'")
    proxy = Proxy(binary, work, "calhost")
    try:
        request = (f"GET http://127.0.0.1:{upstream.port}/ HTTP/1.1\r\n"
                   f"Host: 127.0.0.1:{upstream.port}\r\n"
                   "Connection: close\r\n\r\n").encode()
        closed, received = exchange(proxy.port, request, 15)
        line = status_line(received)
        assert closed and " 403 " in line, (
            "CVE-2026-125371: 'Allow calhost' admitted a client that "
            f"resolves to 'localhost': {line!r}")
        print(f"ok: 'Allow calhost' refused a 'localhost' client: {line}")
    finally:
        proxy.stop()


def main(argv):
    binary = pathlib.Path(argv[1]) if len(argv) > 1 else INSTALLED
    assert binary.is_file(), f"build the source recipe first: {binary}"
    work = pathlib.Path(tempfile.mkdtemp(prefix="tinyproxy-check-"))
    upstream = Upstream()
    upstream.start()
    try:
        check_chunk_size_bound(binary, work, upstream)
        check_hostname_acl(binary, work, upstream)
    except AssertionError as error:
        print(f"FAILED: {error}\nlogs: {work}", file=sys.stderr)
        return 1
    finally:
        upstream.listener.close()
    shutil.rmtree(work)
    print("ok: CVE-2026-3945 and CVE-2026-125371 fixes behave as expected")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
