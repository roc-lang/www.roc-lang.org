# Roc website

Contains everything needed to build [www.roc-lang.org](https://www.roc-lang.org/).

The build uses the new Zig-based Roc compiler pinned in `website/build_website.roc`
and the basic-ssg platform. It also downloads the `roc-lang/examples` commit
configured in `website/examples.json`. Each example with validation actions pins
its own Roc version in its `app` header (a release like `roc: "0.1.0"` or a nightly
like `roc: "nightly-..."`) and is validated with that version; the website's compiler
is used when the pins match, otherwise the pinned version is downloaded.

The build requires Node.js 24 (see `.node-version`), `bash`, `curl`, `python3`,
`tar`, `unzip`, `patch`, and standard Unix file tools.

Build with:

```sh
cd website
roc build build_website.roc
./build_website --roc="$(command -v roc)"
```

Omit `--roc` to let the build download the compiler pinned in `build_website.roc`.
`/docs/main/` is built with the [main docs nightly](#main-docs-nightly) instead,
which the build downloads with its matching source. To use a local compiler for
those docs, pass `--docs-roc=/path/to/roc`, plus `--roc-src=/path/to/source` if it
is not inside its source checkout. Additional options are:

```sh
./build_website --cache   # reuse downloaded/generated dependencies
./build_website --minify  # production asset minification; requires minify on PATH
./build_website --examples-only # fetch, validate, and render examples only
./build_website --main-docs-only # build only what /docs/main/ needs
```

Every build runs the validation actions for the enabled examples in `website/examples.json`.
The manifest pins the repository and revision and describes each published
example like this:

```json
{
  "directory": "FizzBuzz",
  "title": "FizzBuzz",
  "category": "getting-started",
  "description": "Use conditions and arithmetic to solve the classic FizzBuzz exercise.",
  "validation": ["build:main.roc", "test:main.roc"]
}
```

Validation actions support `build`, `build-dev`, `test`, and `check`.
Use an empty `validation` list for prose-only examples or examples awaiting
migration; these are labeled "not validated" on the examples index and do not
require a compiler pin. Include "awaiting migration" in the title when the code
is not yet compatible.

Examples are enabled by default. Set `"enabled": false` to keep an entry's metadata
while excluding it from the index, generated pages, and validation runs. Categories
and subcategories with no enabled examples are also omitted. Unlike an empty
`validation` list, this prevents the example from being published at all.

The manifest's `categories` list defines the section order and stable anchor IDs:

```json
{ "id": "getting-started", "title": "Getting started" }
```

Each example belongs to one category and has a short description of what it
teaches. Categories with no examples are omitted from the page and its navigation.
Examples retain their manifest order within each category; place simpler examples
first, before those that build on their concepts. An optional
`subcategory` groups related entries under a subheading, such as `basic-cli` in
Platforms; subcategories appear in the order they are first used, after any
ungrouped entries. Existing example URLs do not depend on these categories.

`website/examples.py` validates the manifest and generates the categorized index.
`website/prepare_examples.sh` copies every enabled example and runs its configured validation
actions, regardless of its category. Check the manifest and index logic locally with:

```sh
python3 -m unittest discover -s ci_scripts -p 'test_examples.py'
```

To update the dependency, select a commit already on `roc-lang/examples/main`,
update the `revision` and examples in `website/examples.json`, and rebuild. Each example’s page shows the Roc version used to validate it.

Preview the result with:

```sh
python3 serve.py build 8080
```

## Documentation versions

The builtin docs are published per version:

- `/docs/stable/` and `/docs/<version>/` (e.g. `/docs/0.1.0/`): the docs of each
  release listed in `website/stable-releases.txt`; `/docs/stable/` shows the last
  one. Stable releases don't ship `docs.tar.gz`, so the build downloads
  `docs-<version>.tar.gz` from this repository's `docs-<version>` release. If
  that release doesn't exist, the build generates the docs with the release's
  own compiler and source (about 120 MB of downloads), caching the result in
  `website/.cache/docs/<version>`.
- `/docs/main/`: generated with the nightly in `website/main-docs-version.txt`.
  Every page names the `roc-lang/roc` commit it was built from.
- `/docs/alpha3/` and `/docs/alpha4/`: downloaded from those releases.

The website links to `/docs/stable/`. `website/docs_versions.py` gives every
release and main docs page with a counterpart in `/docs/stable/` a canonical link
to it, so search engines send visitors there whichever version they indexed. It
marks all alpha pages `noindex`, adds a banner linking to the stable docs on
every page of the other versions, and writes `sitemap.xml`. The
**Update stable installers** workflow appends each new stable release to
`website/stable-releases.txt`, so merging its PR also publishes that release's
docs and moves `/docs/stable/` to it.

Check the script with:

```sh
python3 -m unittest discover -s ci_scripts -p 'test_docs_versions.py'
```

To spare deploys from generating a new release's docs, upload them once by hand
after a local build has generated them:

```sh
cd website/.cache/docs
version=0.2.0
cp -R "$version" "/tmp/docs-$version"
COPYFILE_DISABLE=1 tar --no-mac-metadata --no-xattrs -czf "/tmp/docs-$version.tar.gz" -C /tmp "docs-$version"
gh release create "docs-$version" "/tmp/docs-$version.tar.gz" --latest=false \
  --title "Roc $version docs" --notes "Generated builtin docs for Roc $version, used by the website build."
```

The archive must contain a single top-level directory holding the docs.
Drop `--no-mac-metadata` on Linux.

### Main docs nightly

The **Update main docs nightly** workflow runs daily. It pins the newest nightly in
`website/main-docs-version.txt`, opens or refreshes one PR, and asks for review.
Only `/docs/main/` uses this pin, so the workflow only builds and checks those
docs, and comments on the PR if that fails. If someone else pushes a fix to the PR
branch, daily updates pause until the PR is merged or closed.

To run the same check from the repository root, with the site's pinned compiler on `PATH`:

```sh
roc ci_scripts/test_main_docs.roc
```

## Generated documentation header

The website build adds its shared navigation header to `build/docs/main` and to
the docs of every stable release after both the website and compiler
documentation have been generated. The
`docs-runtime-highlights` post-processor copies the header from the generated
`community.html`, so navigation links have a single source in `static_site_gen.roc`.
`site-header.css` is shared with ordinary website pages; `docs-site.css` and
`docs-site.js` adapt the docs layout while retaining its sidebar and search.

The docs landing content lives in
`website/tools/docs-runtime-highlights/getting_started.html`. It is embedded by
the post-processor inside the docs streaming-navigation boundaries.

This is a website-only transformation. It does not change the compiler's API
documentation generator. Running the post-processor without its optional
`website-page` argument also retains the original package header.

Run the post-processor tests with Go installed:

```sh
go -C website/tools/docs-runtime-highlights test ./...
```

## Stable installer releases

The **Update stable installers** workflow checks `roc-lang/roc` daily. Use **Run workflow**
to check immediately after publishing a release. It opens or refreshes one PR with both
installer version pins, the SHA-256 digests for all five supported archives, and the
release added to `website/stable-releases.txt`. CI runs the installers on Linux, macOS,
and Windows. Merging the PR promotes the release, installers and docs, on the next
website build.

## Browser compiler updates

`website/compiler-wasm.json` pins the homepage's browser compiler and checksum.
The manually triggered nightly updater targets the nightly pinned by the examples
and checks for `echo.wasm.zst`. Builds verify and optimize the download; CI tests the
resulting Wasm. Until that artifact is published, `release: null` keeps using the
checked-in compiler with checksum verification.

## Redirects

Old URLs that must not 404 (they are still linked from elsewhere, e.g. the
READMEs in `roc-lang/examples`, and anything pointing at the old
`/builtins/<Module>` docs) are redirected via `website/public/_redirects`, which
Cloudflare applies to both `roc-lang.org` and `www.roc-lang.org`. Add one rule
per line as `/old-path /new-path 301`; `/old/* /new/:splat 301` redirects a whole
subtree, and `/old/:name /new/:name 301` redirects a single path segment.

Cloudflare matches the exact ("static") rules first, wherever they sit in the
file, and only then the ones with a splat or a placeholder ("dynamic") -- and
between two dynamic rules that both match, file order is *not* honored: a
catch-all `/builtins/*` won over an earlier `/builtins/main/*`, sending
`/builtins/main/Str` to a nonexistent `/docs/main/main/Str`. So dynamic rules
must not overlap each other; carve out exceptions with static rules instead
(spelling out both the slashed and unslashed form, since Cloudflare has no
trailing-slash fallback).

Nothing on the site links to these old URLs, so the link checker can't reach
them. `ci_scripts/check-redirects.sh` checks them instead — it runs daily and on
every preview deployment, and fails if a rule in `_redirects` has no test case,
so add one there alongside any new rule:

```sh
./ci_scripts/check-redirects.sh                             # production
./ci_scripts/check-redirects.sh --base-url http://localhost:8080
```

These rules used to be written by `write_builtins_redirects!` in
`build_website.roc`; they are a checked-in file now because nothing in them is
derived from the build any more.

`serve.py` applies `_redirects` too, so a local preview behaves like production.

## Website tutorial

The single-page tutorial is `website/content/tutorial/index.md`, updated from
the supplied Roc 0.1.0 tutorial draft. Its provenance and update date are
recorded in its opening comment. When refreshing it, preserve the prose and code,
use `roc` fences instead of GitHub's `ruby` fallback, retain heading anchors and
the contents list, and make links to this website relative.

## Website content in documentation search

With a compiler that generates `search-index.html`, full and cached website builds
add every enabled example's title, description, Markdown, and Roc source to the
“Guides & examples” search category of `/docs/main/` and of every stable release. Results link to the published README page.
The generated FAQ is also indexed, with question and subsection headings linking
to their anchors. FAQ results use full-page navigation, like examples.
Disabled examples are excluded. Missing source or destination pages fail indexing.
When the compiler source provides `docs/search.tsv`, the build also passes it to
the generator to include curated operators and aliases.
The website owns this integration; the compiler has no dependency on its content.
Older compilers without prose search print a notice and retain their API search.

The website build applies `website/tools/docs-search-0.1.0.patch` to the
generated search scripts of the 0.1.0 stable docs, and of `/docs/main/` as long as
it applies to them; otherwise it says that it skipped the patch.
Stable docs are patched in each build's copy, so `website/.cache/docs` and the
uploaded `docs-<version>` archives stay pristine. The patch normalizes
documentation text when the search index loads and lets multiple sections render
in one animation frame.

To refresh the index after generating the example pages:

```sh
cd website
python3 examples.py search examples.json content/examples build/examples build/docs/main/search-index.html
python3 search.py build/faq.html build/docs/main/search-index.html
```
