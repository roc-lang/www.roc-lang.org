import re
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import update_stable_installers as updater


def release(tag, **fields):
    return {"tag_name": tag, "draft": False, "prerelease": False, **fields}


class StableReleaseTests(unittest.TestCase):
    def test_selects_highest_published_stable_version_across_pages(self):
        old = release("0.1.9")
        ignored = [release("nightly"), release("alpha4-rolling"), release("0.1.0_RC1"),
                   release("3.0.0", draft=True), release("2.0.0", prerelease=True)]
        newest = release("0.1.10")
        first_page = ignored + [old] * (100 - len(ignored))
        with patch.object(updater, "fetch_json", side_effect=[first_page, [newest]]):
            self.assertEqual(updater.latest_stable(), newest)
        with patch.object(updater, "fetch_json", return_value=ignored):
            self.assertIsNone(updater.latest_stable())


class InstallerPinTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.sh = Path(temp.name) / "install_roc.sh"
        self.ps1 = Path(temp.name) / "install_roc.ps1"
        self.sh.write_text(re.sub(r'^VERSION="[^"]+"$', 'VERSION="0.1.0_RC1"',
                                  Path(updater.SH_PATH).read_text(), flags=re.M))
        self.ps1.write_text(re.sub(r'^\$Version = "[^"]+"$', '$Version = "0.1.0_RC1"',
                                   Path(updater.PS1_PATH).read_text(), flags=re.M))
        self.assets = [
            {"name": f"roc-{platform}-0.1.0.{ext}", "state": "uploaded", "digest": f"sha256:{i:064x}"}
            for i, (platform, ext) in enumerate([
                ("linux_arm64", "tar.gz"), ("linux_x86_64", "tar.gz"),
                ("macos_apple_silicon", "tar.gz"), ("macos_x86_64", "tar.gz"),
                ("windows_x86_64", "zip"),
            ], start=1)
        ]

    def update(self):
        return updater.update_installers(release("0.1.0", assets=self.assets), self.sh, self.ps1)

    def test_promotes_both_installers_once(self):
        self.assertTrue(self.update())
        self.assertIn('VERSION="0.1.0"', self.sh.read_text())
        self.assertIn('$Version = "0.1.0"', self.ps1.read_text())
        for i, name in enumerate(["SHA_LINUX_ARM64", "SHA_LINUX_X86_64", "SHA_MACOS_ARM64", "SHA_MACOS_X86_64"], start=1):
            self.assertIn(f'{name}="{i:064x}"', self.sh.read_text())
        self.assertIn(f'$Sha_Windows_x86_64 = "{5:064x}"', self.ps1.read_text())
        self.assertFalse(self.update())

    def test_incomplete_release_preserves_both_files(self):
        before = self.sh.read_bytes(), self.ps1.read_bytes()
        windows = self.assets.pop()
        for asset in [None, dict(windows, digest=None), dict(windows, digest="sha256:bad"),
                      dict(windows, state="starter")]:
            with self.subTest(asset=asset):
                if asset:
                    self.assets.append(asset)
                with self.assertRaisesRegex(ValueError, "windows_x86_64"):
                    self.update()
                self.assertEqual((self.sh.read_bytes(), self.ps1.read_bytes()), before)
                if asset:
                    self.assets.pop()

    def test_rejects_a_downgrade(self):
        self.ps1.write_text(self.ps1.read_text().replace("0.1.0_RC1", "0.1.1"))
        with self.assertRaisesRegex(ValueError, "newer installer pin"):
            self.update()


class StableReleasesListTests(unittest.TestCase):
    def test_appends_a_new_release_once(self):
        with tempfile.TemporaryDirectory() as directory:
            releases = Path(directory) / "stable-releases.txt"
            releases.write_text("# Stable releases\n0.1.0\n")
            self.assertTrue(updater.add_stable_release("0.2.0", releases))
            self.assertFalse(updater.add_stable_release("0.2.0", releases))
            self.assertFalse(updater.add_stable_release("0.1.0", releases))
            self.assertEqual(releases.read_text(), "# Stable releases\n0.1.0\n0.2.0\n")

    def test_checked_in_list_ends_with_the_installer_pin(self):
        lines = updater.STABLE_RELEASES_PATH.read_text().splitlines()
        releases = [line for line in lines if line.strip() and not line.startswith("#")]
        pin = re.search(r'^VERSION="([^"]+)"$', Path(updater.SH_PATH).read_text(), re.M)[1]
        self.assertEqual(releases[-1], pin)
