## `getmail6` from source: the getmail mail retriever, a pure-Python
## application.
##
## getmail6 6.21.4 (upstream writes it `6.21.04`; tag `v6.21.04`), the
## source distribution upstream publishes on PyPI. It needs nothing beyond
## the Python 3 standard library (3.7 or later, as its documentation
## states); its optional keyring and Kerberos imports are skipped when the
## modules are absent.
##
## Built from this recipe, before the certificate change below: a
## path-mode `repro build` on Linux x86_64 on 2026-12-10; the installed
## `getmail --version` printed `getmail 6.21.04` under Python 3.13.
##
## ## Source and sha256
##
## The sha256 is the one PyPI publishes for `getmail6-6.21.4.tar.gz`, and
## it matched the bytes downloaded from the URL below on 2026-12-10.
##
## ## Server certificates are verified by default
##
## Upstream getmail6 verifies an SSL server's certificate and host name only
## when the retriever sets `ca_certs`; otherwise its POP3-over-SSL and
## IMAP-over-SSL connections accept any certificate. The recipe carries a
## small change to `getmailcore/utilities.py` so that an SSL retriever
## without `ca_certs` uses the system CA bundle: the first file found among
## `$SSL_CERT_FILE`, Python's default CA file,
## `/etc/ssl/certs/ca-certificates.crt`, `/etc/pki/tls/certs/ca-bundle.crt`,
## `/etc/ssl/ca-bundle.pem`, `/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem`
## and `/etc/ssl/cert.pem`. Setting it also turns on getmail's own host name
## check (against `ssl_cert_hostname`, or else `server`). When no bundle is
## found, getmail stops with a configuration error that names `ca_certs`
## and `ssl_fingerprints`.
##
## The opt-outs are explicit:
## * `ssl_fingerprints` pins the server certificate instead, as upstream
##   does; a retriever that sets it gets no default bundle, so a server with
##   a self-signed certificate keeps working.
## * `GETMAIL_NO_DEFAULT_CA_CERTS=1` in the environment restores upstream's
##   behaviour: no default bundle and no verification.
##
## An explicit `ca_certs` behaves as upstream. The change is applied to the
## installed copy with `sed`, and the build fails if it did not apply.
##
## ## Layout
##
## There is nothing to compile, so the recipe lays the application out the
## way the catalog's other Python applications are laid out, instead of
## running upstream's `setup.py`: the `getmailcore` package and the Python
## scripts go to `share/getmail6/`, and each script gets a relocatable
## `/bin/sh` launcher in `bin/` that runs it with `python3` from `PATH`.
## Python puts the script's own directory first on its module path, so the
## launcher needs no `PYTHONPATH`. `getmails`, a shell script that runs
## `getmail` from `PATH`, is installed as it is. The manual pages and the
## documentation go where upstream's `setup.py` puts them, `share/man/man1`
## and `share/doc/getmail`.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/ge/getmail6/package.nix` builds it with
## `buildPythonApplication` and setuptools, which installs the same files
## with interpreter-specific shebangs. Nothing here is compiled and the
## scripts have no entry points to generate, so the launchers above give
## the same result without setuptools at build time. nixpkgs exposes no
## build options for getmail6; Spack does not package it.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/types
import repro_dsl_stdlib/packages/system_tools

const
  Getmail6Version* = "6.21.4"
  Getmail6SourceUrl* =
    "https://files.pythonhosted.org/packages/source/g/getmail6/getmail6-" &
      Getmail6Version & ".tar.gz"
  Getmail6SourceHash* =
    "794cc4d4a6817b3fdc60b1e0b64c0e6af6cb5b660bec26336b0c8d95f825cbc1"
  Getmail6SourceRevision* = "v6.21.04"
  Getmail6SourceRepository* = "https://github.com/getmail6/getmail6"
  Getmail6PythonScripts* = [
    "getmail", "getmail_fetch", "getmail_maildir", "getmail_mbox",
    "getmail-gmail-xoauth-tokens",
  ]
  Getmail6Executables* = [
    "getmail", "getmail_fetch", "getmail_maildir", "getmail_mbox",
    "getmail-gmail-xoauth-tokens", "getmails",
  ]
  Getmail6NativeBuildDeps* = [
    "sh",
    "mkdir",
    "cp",
    "chmod",
    "sed",
    "grep",
  ]
  Getmail6DefaultCaCertsPy* = [
    "#######################################",
    "# reprobuild-packages: verify server certificates by default. An SSL",
    "# retriever without ca_certs uses the system CA bundle, which also turns",
    "# on the host name check in CertMixIn. ssl_fingerprints pins the",
    "# certificate instead; GETMAIL_NO_DEFAULT_CA_CERTS=1 keeps the upstream",
    "# unverified default.",
    "SYSTEM_CA_BUNDLES = (",
    "    \"/etc/ssl/certs/ca-certificates.crt\",",
    "    \"/etc/pki/tls/certs/ca-bundle.crt\",",
    "    \"/etc/ssl/ca-bundle.pem\",",
    "    \"/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem\",",
    "    \"/etc/ssl/cert.pem\",",
    ")",
    "",
    "def default_ca_certs(conf):",
    "    opt_out = os.environ.get(\"GETMAIL_NO_DEFAULT_CA_CERTS\")",
    "    if ssl is None or opt_out == \"1\":",
    "        return None",
    "    if conf.get(\"ssl_fingerprints\"):",
    "        return None",
    "    candidates = [os.environ.get(\"SSL_CERT_FILE\"),",
    "                  ssl.get_default_verify_paths().cafile]",
    "    candidates.extend(SYSTEM_CA_BUNDLES)",
    "    for path in candidates:",
    "        if path and os.path.isfile(path):",
    "            conf[\"ca_certs\"] = path",
    "            return path",
    "    raise getmailConfigurationError(",
    "        \"no CA bundle found to verify the server certificate; \"",
    "        \"set ca_certs or ssl_fingerprints\"",
    "    )",
    "",
  ]
    # Inserted into `getmailcore/utilities.py` ahead of `check_ca_certs`.
  Getmail6Utilities* = "$out/share/getmail6/getmailcore/utilities.py"
  Getmail6RuntimeDeps* = [
    "python3 >=3.7",
  ]

package getmail6Source:
  versions:
    "6.21.4":
      sourceRevision = Getmail6SourceRevision
      sourceUrl = Getmail6SourceUrl
      sourceRepository = Getmail6SourceRepository

  fetch:
    url: Getmail6SourceUrl
    sha256: Getmail6SourceHash
    # The sdist wraps its tree in one `getmail6-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "chmod"
    # The certificate-verification change to the installed copy.
    "sed"
    "grep"

  buildDeps:
    discard

  executable getmail:
    build:
      # The fourth action applies the certificate-verification change. Its
      # sed replacement is built from `Getmail6DefaultCaCertsPy`, whose
      # lines carry no `'`, `|`, `&` or backslash, so they go in verbatim.
      shell "mkdir -p $out/bin $out/share/getmail6 $out/share/man/man1 $out/share/doc/getmail"
      shell "cp -R $extracted/getmailcore $extracted/getmail $extracted/getmail_fetch $extracted/getmail_maildir $extracted/getmail_mbox $extracted/getmail-gmail-xoauth-tokens $out/share/getmail6/"
      shell "for s in getmail getmail_fetch getmail_maildir getmail_mbox getmail-gmail-xoauth-tokens; do printf '#!/bin/sh\\nGETMAIL_BIN_DIR=${0%%/*}\\n[ \"$GETMAIL_BIN_DIR\" = \"$0\" ] && GETMAIL_BIN_DIR=.\\nGETMAIL_ROOT=$(CDPATH= cd -- \"$GETMAIL_BIN_DIR/../share/getmail6\" && pwd)\\nexec python3 \"$GETMAIL_ROOT/%s\" \"$@\"\\n' \"$s\" > $out/bin/$s; done"
      shell "sed -i -e 's|^def check_ca_certs(conf):$|" &
        Getmail6DefaultCaCertsPy.join("\\n") & "\\n&|' -e " &
        "'s|^    ca_certs = conf\\[.ca_certs.\\]$|&\\n" &
        "    if ca_certs is None:\\n" &
        "        ca_certs = default_ca_certs(conf)|' " & Getmail6Utilities &
        "; grep -q '^def default_ca_certs(conf):$' " & Getmail6Utilities &
        "; grep -q '^        ca_certs = default_ca_certs(conf)$' " &
        Getmail6Utilities
      shell "cp $extracted/getmails $out/bin/getmails"
      shell "chmod 0755 $out/bin/getmail $out/bin/getmail_fetch $out/bin/getmail_maildir $out/bin/getmail_mbox $out/bin/getmail-gmail-xoauth-tokens $out/bin/getmails"
      shell "cp $extracted/docs/getmail.1 $extracted/docs/getmails.1 $extracted/docs/getmail_fetch.1 $extracted/docs/getmail_maildir.1 $extracted/docs/getmail_mbox.1 $out/share/man/man1/"
      shell "cp $extracted/README $extracted/docs/BUGS $extracted/docs/COPYING $extracted/docs/CHANGELOG $extracted/docs/THANKS $extracted/docs/configuration.html $extracted/docs/configuration.txt $extracted/docs/documentation.html $extracted/docs/documentation.txt $extracted/docs/faq.html $extracted/docs/faq.txt $extracted/docs/getmaildocs.css $extracted/docs/getmailrc-examples $extracted/docs/troubleshooting.html $extracted/docs/troubleshooting.txt $out/share/doc/getmail/"

  executable getmail_fetch:
    discard

  executable getmail_maildir:
    discard

  executable getmail_mbox:
    discard

  # Backticks because the name carries hyphens.
  executable `getmail-gmail-xoauth-tokens`:
    discard

  executable getmails:
    ## Runs `getmail` once per rc file; needs `getmail`, `id` and `pgrep`
    ## on `PATH`.
    discard

  runtimeDeps:
    "python3 >=3.7"
