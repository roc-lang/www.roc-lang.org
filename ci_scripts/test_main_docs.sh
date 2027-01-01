#!/usr/bin/env bash
# Builds /docs/main/ with the nightly in website/main-docs-version.txt and checks it.
# Needs the website's pinned Roc compiler on PATH.
set -euo pipefail
cd "$(dirname "$0")/../website"
roc build build_website.roc
./build_website --roc="$(command -v roc)" --main-docs-only
python3 ../ci_scripts/check_main_docs.py build main-docs-version.txt
