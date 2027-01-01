#!/usr/bin/env python3
"""Point search engines and readers at the latest stable docs.

Usage: python3 docs_versions.py BUILD_DIR LATEST_STABLE

/docs/stable/ holds the docs of the latest stable release, which are also served
at /docs/<version>/. Every release and main docs page with a counterpart in
/docs/stable/ gets a canonical link to it, so search results go to /docs/stable/
whatever version they found. Pre-release pages (e.g. alpha4) are marked noindex
instead, because search engines may ignore a canonical link between pages that
differ this much. Pages not for the latest stable release get a banner linking to
it; on main docs it also names the Roc commit in docs/main/roc-commit.txt. Also
writes BUILD_DIR/sitemap.xml, which lists /docs/stable/ as the only docs.

Safe to run again on the same build: earlier insertions are replaced.
"""

import re
import sys
from html import escape
from pathlib import Path

SITE = "https://www.roc-lang.org"
RELEASE = re.compile(r"v?[0-9]+\.[0-9]+\.[0-9]+")
COMMIT = re.compile(r"[0-9a-f]{7,40}")
START, END = "<!--docs-version-->", "<!--/docs-version-->"
INSERTED = re.compile(re.escape(START) + ".*?" + re.escape(END), re.S)
NOTE = re.compile(r'(<p class="docs-version-note"[^>]*>).*?(</p>)', re.S)
TITLE = re.compile(r"<title>(.*?) Docs</title>")
# Generated docs stream the page content after this marker during soft navigation,
# so a banner placed after it links to the counterpart of the page being shown.
STREAM_START = "<!--!\x00-->"
BANNER_STYLE = ("margin:12px 0;padding:8px 12px;border:1px solid #7d59dd;"
                "border-radius:6px;background:rgba(125,89,221,.12)")


def kind(version, latest):
    if version in ("stable", latest):
        return "stable"
    if version == "main":
        return "main"
    return "release" if RELEASE.fullmatch(version) else "prerelease"


def pages(root):
    """Docs pages as (path below the version, file), e.g. ("List/", .../List/index.html)."""
    for page in sorted(root.rglob("index.html")):
        relative = page.parent.relative_to(root).as_posix()
        yield ("" if relative == "." else relative + "/"), page


def main_commit(docs_dir):
    """The roc-lang/roc commit the main docs were generated from, if recorded."""
    path = docs_dir / "main" / "roc-commit.txt"
    commit = path.read_text(encoding="utf-8").strip() if path.is_file() else ""
    return commit if COMMIT.fullmatch(commit) else None


def banner(version, page_kind, latest, target, commit):
    if page_kind == "main":
        at = ""
        if commit:
            at = (f' (commit <a href="https://github.com/roc-lang/roc/commit/{commit}">'
                  f"<code>{commit}</code></a>)")
        viewing = f"Roc’s main branch{at}, which nightly builds are made from"
    elif page_kind == "release":
        viewing = f"Roc {escape(version)}, an older release"
    else:
        viewing = f"Roc {escape(version)}, an old pre-release"
    return (f'<div class="docs-version-banner" role="note" style="{BANNER_STYLE}">'
            f"You’re viewing the docs for {viewing}. "
            f'<a href="{target}">See the docs for the latest stable release, {escape(latest)}</a>.'
            "</div>")


def insert_banner(html, block):
    content = html.find('<div class="main-content">')
    if content != -1:
        stream = html.find(STREAM_START, content)
        at = stream + len(STREAM_START) if stream != -1 else html.index(">", content) + 1
    else:
        tag = re.search(r"<main\b[^>]*>", html) or re.search(r"<body\b[^>]*>", html)
        if tag is None:
            return html
        at = tag.end()
    return html[:at] + block + html[at:]


def mark_page(html, version, page_kind, latest, counterpart, commit):
    html = INSERTED.sub("", html)
    if page_kind == "prerelease":
        head = '<meta name="robots" content="noindex">'
    elif counterpart is not None:
        head = f'<link rel="canonical" href="{SITE}{counterpart}">'
    else:
        head = ""
    if head:
        html = html.replace("</head>", START + head + END + "</head>", 1)

    if page_kind != "stable":
        target = counterpart or "/docs/stable/"
        html = insert_banner(html, START + banner(version, page_kind, latest, target, commit) + END)

    if page_kind == "stable":
        note = (f"These docs are for Roc {escape(latest)}, the latest stable release. "
                'Using a nightly build? See the <a href="/docs/main/">main branch docs</a>.')
        html = NOTE.sub(lambda m: m[1] + note + m[2], html, count=1)

    # Generated titles like "List Docs" don't say which language they document.
    suffix = {"stable": "Roc Docs", "main": "Roc Nightly Docs"}.get(page_kind, f"Roc {version} Docs")
    return TITLE.sub(lambda m: m[0] if "Roc" in m[1] else f"<title>{m[1]} | {escape(suffix)}</title>",
                     html, count=1)


def mark_docs(docs_dir, latest):
    stable = docs_dir / "stable"
    if not stable.is_dir():
        raise SystemExit(f"{stable} is missing")
    commit = main_commit(docs_dir)
    for root in sorted(p for p in docs_dir.iterdir() if p.is_dir()):
        page_kind = kind(root.name, latest)
        for relative, page in pages(root):
            counterpart = f"/docs/stable/{relative}" if (stable / relative / "index.html").is_file() else None
            html = page.read_text(encoding="utf-8")
            updated = mark_page(html, root.name, page_kind, latest, counterpart, commit)
            if updated != html:
                page.write_text(updated, encoding="utf-8")


def sitemap_urls(build_dir):
    for page in sorted(build_dir.rglob("*.html")):
        relative = page.relative_to(build_dir).as_posix()
        if relative == "404.html" or relative.endswith("/search-index.html"):
            continue
        if relative.startswith("docs/") and not relative.startswith("docs/stable/"):
            continue
        if relative == "index.html" or relative.endswith("/index.html"):
            yield SITE + "/" + relative.removesuffix("index.html")
        else:
            yield SITE + "/" + relative.removesuffix(".html")


def write_sitemap(build_dir):
    entries = "".join(f"  <url><loc>{escape(url)}</loc></url>\n" for url in sitemap_urls(build_dir))
    (build_dir / "sitemap.xml").write_text(
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        f"{entries}</urlset>\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit(__doc__.split("\n\n")[1])
    build = Path(sys.argv[1])
    mark_docs(build / "docs", sys.argv[2])
    write_sitemap(build)
