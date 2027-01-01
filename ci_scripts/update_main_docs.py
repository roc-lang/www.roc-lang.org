#!/usr/bin/env python3
"""Pin the newest Roc nightly in website/main-docs-version.txt, which builds /docs/main/.

Prints the new nightly if the pin changed, and nothing otherwise.
"""

import os
import re

from update_roc_release import REPO_ROOT, fetch_json

RELEASES_API = "https://api.github.com/repos/roc-lang/nightlies/releases?per_page=30"
VERSION_PATH = os.path.join(REPO_ROOT, "website", "main-docs-version.txt")
# Excludes variants such as nightly-<date>-<commit>-safe.
TAG_RE = re.compile(r"nightly-(\d{4}-\d{2}-\d{2}-[0-9a-f]+)")
PIN_RE = re.compile(r"^nightly-\S+$", re.M)
# The website deploys on Linux; local builds are mostly on Apple Silicon.
REQUIRED_PLATFORMS = ("linux_x86_64", "macos_apple_silicon")


def newest_nightly(releases):
    """Return the tag of the newest published nightly with the required assets."""
    usable = []
    for release in releases:
        tag = TAG_RE.fullmatch(release["tag_name"])
        if not tag or release["draft"]:
            continue
        assets = {asset["name"] for asset in release["assets"]}
        if all(f"roc_nightly-{platform}-{tag[1]}.tar.gz" in assets for platform in REQUIRED_PLATFORMS):
            usable.append((release["published_at"], release["tag_name"]))
    if not usable:
        raise SystemExit("No usable nightly release found")
    return max(usable)[1]


def main():
    tag = newest_nightly(fetch_json(RELEASES_API))
    with open(VERSION_PATH, encoding="utf-8") as f:
        text = f.read()
    updated, count = PIN_RE.subn(tag, text)
    if count != 1:
        raise SystemExit(f"Expected one nightly pin in {VERSION_PATH}")
    if updated != text:
        with open(VERSION_PATH, "w", encoding="utf-8") as f:
            f.write(updated)
        print(tag)


if __name__ == "__main__":
    main()
