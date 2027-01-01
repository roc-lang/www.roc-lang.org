"""Tests for the canonical links, banners and sitemap of versioned docs."""

import importlib.util
from pathlib import Path
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("docs_versions", ROOT / "website/docs_versions.py")
docs_versions = importlib.util.module_from_spec(spec)
spec.loader.exec_module(docs_versions)

NEW_PAGE = ('<html><head><title>{title} Docs</title></head><body><main><form></form>'
            '<div class="main-content">\n<!--!\x00-->\n<h1>{title}</h1>{note}<!--!\x1e--></div></main></body></html>')
OLD_PAGE = '<html><head><title>{title} - Documentation</title></head><body><main><form></form><h1>{title}</h1></main></body></html>'
NOTE = '<p class="docs-version-note"></p>'


class DocsVersionsTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.build = Path(temp.name)
        for version in ["stable", "0.1.0", "0.2.0", "main"]:
            self.write(f"docs/{version}/index.html", NEW_PAGE.format(title="Home", note=NOTE))
            self.write(f"docs/{version}/List/index.html", NEW_PAGE.format(title="List", note=""))
            self.write(f"docs/{version}/search-index.html", "<article>index</article>")
        self.write("docs/main/Future/index.html", NEW_PAGE.format(title="Future", note=""))
        self.write("docs/alpha4/List/index.html", OLD_PAGE.format(title="List"))
        self.write("docs/alpha4/Result/index.html", OLD_PAGE.format(title="Result"))
        self.write("index.html", "<html><head></head><body>Home</body></html>")
        self.write("faq.html", "<html><head></head><body>FAQ</body></html>")
        self.write("404.html", "<html><head></head><body>Missing</body></html>")

    def write(self, relative, text):
        path = self.build / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def read(self, relative):
        return (self.build / relative).read_text(encoding="utf-8")

    def run_script(self):
        docs_versions.mark_docs(self.build / "docs", "0.2.0")
        docs_versions.write_sitemap(self.build)

    def test_every_version_points_at_the_stable_counterpart(self):
        self.run_script()
        canonical = '<link rel="canonical" href="https://www.roc-lang.org/docs/stable/List/">'
        for version in ["stable", "0.2.0", "0.1.0", "main"]:
            with self.subTest(version=version):
                self.assertEqual(self.read(f"docs/{version}/List/index.html").count(canonical), 1)

    def test_pages_without_a_stable_counterpart(self):
        self.run_script()
        future = self.read("docs/main/Future/index.html")
        self.assertNotIn("canonical", future)
        self.assertNotIn("noindex", future)
        self.assertIn('href="/docs/stable/">See the docs for the latest stable release, 0.2.0', future)

    def test_prerelease_pages_are_not_indexed(self):
        self.run_script()
        for module in ["List", "Result"]:
            with self.subTest(module=module):
                page = self.read(f"docs/alpha4/{module}/index.html")
                self.assertIn('<meta name="robots" content="noindex">', page)
                self.assertNotIn("canonical", page)

    def test_banners_and_notes(self):
        self.run_script()
        for version in ["stable", "0.2.0"]:
            self.assertNotIn("docs-version-banner", self.read(f"docs/{version}/List/index.html"))
            self.assertIn("These docs are for Roc 0.2.0, the latest stable release.",
                          self.read(f"docs/{version}/index.html"))
        main = self.read("docs/main/List/index.html")
        # Inside the streamed content, so soft navigation keeps the link current.
        self.assertRegex(main, "<!--!\x00-->"r"<!--docs-version--><div class=\"docs-version-banner\"")
        self.assertIn("Roc’s main branch", main)
        self.assertIn('href="/docs/stable/List/"', main)
        self.assertIn("Roc 0.1.0, an older release", self.read("docs/0.1.0/List/index.html"))
        old = self.read("docs/alpha4/List/index.html")
        self.assertIn('<main><!--docs-version--><div class="docs-version-banner"', old)
        self.assertIn("Roc alpha4, an old pre-release", old)
        self.assertIn('<p class="docs-version-note"></p>', self.read("docs/main/index.html"))

    def test_main_banner_names_the_commit(self):
        self.write("docs/main/roc-commit.txt", "abc1234\n")
        self.run_script()
        self.assertIn('main branch (commit <a href="https://github.com/roc-lang/roc/commit/abc1234">'
                      "<code>abc1234</code></a>), which nightly", self.read("docs/main/List/index.html"))
        self.assertNotIn("abc1234", self.read("docs/0.1.0/List/index.html"))

    def test_titles_name_roc_and_version(self):
        self.run_script()
        self.assertIn("<title>List | Roc Docs</title>", self.read("docs/stable/List/index.html"))
        self.assertIn("<title>List | Roc Nightly Docs</title>", self.read("docs/main/List/index.html"))
        self.assertIn("<title>List | Roc 0.1.0 Docs</title>", self.read("docs/0.1.0/List/index.html"))
        self.assertIn("<title>List - Documentation</title>", self.read("docs/alpha4/List/index.html"))

    def test_running_again_changes_nothing(self):
        self.run_script()
        first = {p: p.read_bytes() for p in self.build.rglob("*") if p.is_file()}
        self.run_script()
        self.assertEqual(first, {p: p.read_bytes() for p in self.build.rglob("*") if p.is_file()})

    def test_sitemap_lists_only_stable_docs(self):
        self.run_script()
        sitemap = self.read("sitemap.xml")
        for url in ["/", "/faq", "/docs/stable/", "/docs/stable/List/"]:
            self.assertIn(f"<loc>https://www.roc-lang.org{url}</loc>", sitemap)
        for fragment in ["/404", "/docs/main/", "/docs/0.2.0/", "/docs/alpha4/", "search-index"]:
            self.assertNotIn(fragment, sitemap)


if __name__ == "__main__":
    unittest.main()
