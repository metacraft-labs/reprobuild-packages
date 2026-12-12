"""Regression tests for the package output check (SEC-755)."""

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

import check_package_output
from check_package_output import default_outputs, host_root_markers


class PackageOutputTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="package output ")
        self.addCleanup(self.temp.cleanup)
        self.out = Path(self.temp.name) / "out"
        # A typical module-tree output: nothing in it is a marker.
        for relative in ("bin/searxng",
                         "lib/python3.13/site-packages/searx/__init__.py",
                         "share/python-modules/valkey/__init__.py",
                         "etc/searxng/settings.yml",
                         "share/doc/pkg/home/index.html"):
            self.write(relative)

    def write(self, relative, content=""):
        path = self.out / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content)

    def test_a_clean_output_passes(self):
        self.assertEqual(host_root_markers(self.out), [])

    def test_a_copied_root_is_refused_wherever_it_lands(self):
        # The shapes a copied filesystem root leaves, at the top of the
        # output and inside a tree assembled from module roots.
        for place in ("", "lib/python3.13/site-packages/",
                      "share/python-modules/"):
            for relative, why in (
                    ("etc/passwd", "holds etc/passwd"),
                    ("etc/shadow", "holds etc/shadow"),
                    ("etc/group", "holds etc/group"),
                    ("proc/self/status", "holds proc/self"),
                    ("nix/store/abc-x/bin/x", "holds nix/store"),
                    ("home/user/.profile", "holds home beside")):
                with self.subTest(place=place, relative=relative):
                    self.tearDown_out()
                    self.write(place + relative)
                    if relative.startswith("home/"):
                        self.write(place + "usr/bin/env")
                    markers = host_root_markers(self.out)
                    self.assertTrue(
                        any(m.startswith((place.rstrip("/") or ".") + ":")
                            and why in m for m in markers), markers)

    def tearDown_out(self):
        for current, dirs, files in os.walk(self.out, topdown=False):
            for name in files:
                os.unlink(os.path.join(current, name))
            for name in dirs:
                path = os.path.join(current, name)
                if os.path.islink(path):
                    os.unlink(path)
                else:
                    os.rmdir(path)

    def test_a_symbolic_link_to_root_is_refused(self):
        link = self.out / "share/python-modules/escape"
        link.symlink_to("/")
        self.assertEqual(host_root_markers(self.out),
                         ["share/python-modules/escape: symbolic link to /"])

    def test_symbolic_links_are_not_followed(self):
        # A link to /etc is reported as nothing more than it is, and the
        # walk does not read through it.
        (self.out / "lib/system-etc").symlink_to("/etc")
        self.assertEqual(host_root_markers(self.out), [])

    def test_links_out_of_the_output_are_not_read_as_markers(self):
        # A package that ships `etc -> /etc` (or `nix`, `proc` links) holds
        # links, not the files they lead to.
        for name, target in (("etc", "/etc"), ("nix", "/nix"),
                             ("proc", "/proc"), ("home", "/home")):
            with self.subTest(name):
                self.tearDown_out()
                self.write("usr/bin/tool")
                (self.out / name).symlink_to(target)
                self.assertEqual(host_root_markers(self.out), [])
        # Inside a real directory, an account file is counted even as a
        # link: it is the copied entry.
        self.tearDown_out()
        self.write("etc/profile")
        (self.out / "etc/passwd").symlink_to("/etc/passwd")
        self.assertEqual(host_root_markers(self.out),
                         [".: holds etc/passwd"])

    def test_an_allowed_directory_is_left_out(self):
        self.write("share/pkg/tests/data/root/etc/passwd")
        self.assertEqual(host_root_markers(self.out),
                         ["share/pkg/tests/data/root: holds etc/passwd"])
        for pattern in ("share/pkg/tests/data/root", "*/tests/data/*"):
            with self.subTest(pattern):
                self.assertEqual(host_root_markers(self.out, (pattern,)), [])
        # Another directory is still reported.
        self.write("lib/etc/passwd")
        self.assertEqual(
            host_root_markers(self.out, ("share/pkg/tests/data/root",)),
            ["lib: holds etc/passwd"])

    def test_a_package_etc_alone_passes(self):
        self.write("etc/profile.d/pkg.sh")
        self.write("usr/share/pkg/data")
        self.assertEqual(host_root_markers(self.out), [])

    def test_cli(self):
        script = Path(__file__).with_name("check_package_output.py")
        clean = subprocess.run([sys.executable, str(script), str(self.out)],
                               capture_output=True, text=True)
        self.assertEqual(clean.returncode, 0, clean.stderr)
        self.write("lib/python3.13/site-packages/etc/passwd")
        dirty = subprocess.run([sys.executable, str(script), str(self.out)],
                               capture_output=True, text=True)
        self.assertEqual(dirty.returncode, 1)
        self.assertIn("lib/python3.13/site-packages: holds etc/passwd",
                      dirty.stderr)
        self.assertIn("(SEC-755)", dirty.stderr)
        missing = subprocess.run(
            [sys.executable, str(script), str(self.out / "absent")],
            capture_output=True, text=True)
        self.assertEqual(missing.returncode, 1)
        allowed = subprocess.run(
            [sys.executable, str(script), "--allow",
             "lib/python3.13/site-packages", str(self.out)],
            capture_output=True, text=True)
        self.assertEqual(allowed.returncode, 0, allowed.stderr)

    def test_nothing_to_scan_fails(self):
        with mock.patch.object(check_package_output, "default_outputs",
                               return_value=[]), \
                mock.patch("sys.stderr") as stderr:
            self.assertEqual(check_package_output.main([]), 1)
        written = "".join(call.args[0] for call in stderr.write.call_args_list)
        self.assertIn("no package outputs to scan", written)

    def test_default_outputs_are_the_checkout_build_trees(self):
        checkout = Path(self.temp.name) / "checkout"
        self.assertEqual(default_outputs(checkout), [])
        built = checkout / ".repro/build/from-source-custom/searxng"
        built.mkdir(parents=True)
        (checkout / ".repro/output").mkdir()
        self.assertEqual(default_outputs(checkout),
                         [built, checkout / ".repro/output"])


if __name__ == "__main__":
    unittest.main()
