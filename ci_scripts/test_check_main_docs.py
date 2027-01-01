"""Tests for the checks on generated main docs."""

from pathlib import Path
import tempfile
import unittest

import check_main_docs

BANNER = '<div class="docs-version-banner"><a href="https://github.com/roc-lang/roc/commit/abc1234">x</a></div>'


class CheckMainDocsTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.build = Path(temp.name)
        self.write("docs/main/search-index.html", "")
        self.write("docs/main/roc-commit.txt", "abc1234")
        self.write("docs/main/index.html", BANNER + '<a href="List/#List.map">ok</a>')
        self.page('<a href="../">ok</a><a href="#List">known compiler bug</a><a href="/examples">not checked</a>')

    def write(self, relative, text):
        path = self.build / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def page(self, links):
        self.write("docs/main/List/index.html", BANNER + '<h2 id="List.map">map</h2>' + links)

    def test_good_docs_pass(self):
        self.assertEqual(check_main_docs.check(self.build, "abc1234"), [])

    def test_broken_links_and_anchors_are_reported(self):
        self.page('<a href="../Gone/">x</a><a href="#nope">y</a><a href="/docs/main/#List">z</a>')
        self.assertEqual(check_main_docs.check(self.build, "abc1234"), [
            "/docs/main/List/: broken anchor #nope",
            "/docs/main/List/: broken link ../Gone/",
            "/docs/main/List/: broken anchor /docs/main/#List",
        ])

    def test_wrong_commit_is_reported(self):
        problems = check_main_docs.check(self.build, "def5678")
        self.assertIn("docs were generated from commit abc1234, expected def5678", problems)
        self.assertIn("/docs/main/: banner does not name commit def5678", problems)


if __name__ == "__main__":
    unittest.main()
