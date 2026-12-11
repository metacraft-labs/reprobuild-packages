## Interface and graph-shape tests for the getmail6 source recipe, and a
## version check of a present build output.

import std/[os, sequtils, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl

import ./repro

suite "getmail6Source source recipe":
  test "pins the PyPI source distribution":
    let spec = registeredFetchSpec("getmail6Source")
    check spec.url == Getmail6SourceUrl
    check spec.url == "https://files.pythonhosted.org/packages/source/g/" &
      "getmail6/getmail6-6.21.4.tar.gz"
    check spec.hashHex == Getmail6SourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("getmail6Source")
    check versions.len == 1
    check versions[0].version == Getmail6Version
    check versions[0].sourceRevision == "v6.21.04"
    check versions[0].sourceUrl == Getmail6SourceUrl
    check versions[0].sourceRepository == Getmail6SourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("getmail6Source") ==
      @Getmail6NativeBuildDeps
    check registeredBuildDeps("getmail6Source").len == 0
    check registeredRuntimeDeps("getmail6Source") == @Getmail6RuntimeDeps

  test "publishes every upstream script":
    let artifacts = registeredArtifacts("getmail6Source")
    check artifacts.mapIt(it.artifactName) == @Getmail6Executables
    for artifact in artifacts:
      check artifact.packageName == "getmail6Source"
      check artifact.kind == dakExecutable

  test "install actions copy the application and write launchers":
    let rows = registeredShellActions("getmail6Source")
    check rows.len == 8
    for index, row in rows:
      check row.packageName == "getmail6Source"
      check row.artifactName == "getmail"
      check row.id == "getmail6Source-getmail-" & $(index + 1)
    check rows[1].command.contains("$extracted/getmailcore ")
    for script in Getmail6PythonScripts:
      check rows[1].command.contains("$extracted/" & script & " ")
      check rows[2].command.contains(" " & script & " ") or
        rows[2].command.contains(" " & script & ";")
    check rows[2].command.contains("GETMAIL_BIN_DIR=${0%%/*}")
    check rows[2].command.contains("exec python3 ")
    check not rows[2].command.contains("PYTHONPATH")
    check rows[4].command == "cp $extracted/getmails $out/bin/getmails"
    for name in Getmail6Executables:
      check rows[5].command.contains("$out/bin/" & name)
    check rows[6].command.endsWith("$out/share/man/man1/")
    check rows[7].command.endsWith("$out/share/doc/getmail/")
    for row in rows:
      check "setup.py" notin row.command

  test "the installed copy verifies server certificates by default":
    let patch = registeredShellActions("getmail6Source")[3].command
    check patch.startsWith("sed -i ")
    check patch.contains(Getmail6Utilities)
    check patch.contains("def default_ca_certs(conf):")
    check patch.contains("        ca_certs = default_ca_certs(conf)")
    check patch.contains("GETMAIL_NO_DEFAULT_CA_CERTS")
    check patch.contains("/etc/ssl/certs/ca-certificates.crt")
    # The build fails unless both edits landed.
    # Separate commands, so `set -e` stops the action on any failure.
    check patch.contains("; grep -q '^def default_ca_certs(conf):$' ")
    check patch.contains(
      "; grep -q '^        ca_certs = default_ca_certs(conf)$' ")
    # The sed program is single-quoted, so the inserted lines must not
    # close the quote or the `s|...|...|` command.
    for line in Getmail6DefaultCaCertsPy:
      check '\'' notin line
      check '|' notin line
      check '&' notin line
      check '\\' notin line

const defaultCaCertsProbe = """
import os, sys
sys.path.insert(0, sys.argv[1])
from getmailcore.utilities import check_ca_certs
bundle = sys.argv[2]
# An SSL retriever without ca_certs gets the system bundle, and its conf
# now carries it, which is what turns on the host name check.
conf = {"ca_certs": None, "ssl_fingerprints": (), "server": "mail.example"}
assert check_ca_certs(conf) == bundle, "no default CA bundle"
assert conf["ca_certs"] == bundle, "host name check stays off"
# The connection's certificate check then compares the host name: a
# certificate for another host is refused.
from getmailcore._retrieverbases import CertMixIn
from getmailcore.exceptions import getmailOperationError
class PeerSocket:
    def getpeercert(self, binary_form=False):
        if binary_form:
            return b"certificate"
        return {"subject": (((("commonName", "other.example"),),)),
                "subjectAltName": (("DNS", "other.example"),)}
    def cipher(self):
        return ("TLS_AES_128_GCM_SHA256", "TLSv1.3", 128)
class Connection:
    sock = PeerSocket()
class Retriever(CertMixIn):
    def setup_received(self, sock):
        pass
retriever = Retriever()
retriever.conf = conf
retriever.conn = Connection()
try:
    retriever.ssl_cipher_hash()
    raise AssertionError("host name not checked")
except getmailOperationError as error:
    assert "doesn't match" in str(error), error
# Pinned fingerprints replace CA verification, as upstream.
conf = {"ca_certs": None, "ssl_fingerprints": ("00",)}
assert check_ca_certs(conf) is None
# The explicit opt-out restores the upstream default.
os.environ["GETMAIL_NO_DEFAULT_CA_CERTS"] = "1"
conf = {"ca_certs": None, "ssl_fingerprints": ()}
assert check_ca_certs(conf) is None
assert conf["ca_certs"] is None
print("verified by default")
"""

suite "getmail6 build output":
  test "a present build output reports the pinned version":
    let getmail = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "getmail"
    if not fileExists(getmail):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/getmail6` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(getmail) & " --version")
      check version.exitCode == 0
      check version.output.strip == "getmail 6.21.04"

  test "a present build output verifies server certificates by default":
    let root = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "share" / "getmail6"
    if not fileExists(root / "getmailcore" / "utilities.py"):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/getmail6` first")
    else:
      # A bundle the probe names through SSL_CERT_FILE, so the result does
      # not depend on the host's CA files.
      let bundle = getTempDir() /
        ("getmail6-probe-ca-bundle-" & $getCurrentProcessId() & ".pem")
      writeFile(bundle, "")
      defer: removeFile(bundle)
      let probe = uncontrolledExecCmdEx(
        "env -u GETMAIL_NO_DEFAULT_CA_CERTS SSL_CERT_FILE=" &
        quoteShell(bundle) & " python3 -I -c " &
        quoteShell(defaultCaCertsProbe) & " " & quoteShell(root) & " " &
        quoteShell(bundle))
      check probe.exitCode == 0
      check probe.output.strip == "verified by default"
