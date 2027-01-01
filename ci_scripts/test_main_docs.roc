app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import pf.Cmd
import pf.Env
import pf.OsStr
import pf.Path
import pf.Stderr
import pf.Stdout
import pf.Url
import Nightly

# Builds /docs/main/ with the nightly in website/main-docs-version.txt. Then checks
# that the docs come from that nightly, that every page names its commit, that
# there is a search index, and that links between main docs pages resolve.
#
# Usage, from the repository root: roc ci_scripts/test_main_docs.roc
#
# Needs the website's pinned compiler on PATH, so the app header does not pin another.

docs_url_path = "/docs/main/"

## The generated main docs. Paths are URL paths, such as `/docs/main/List/`.
Docs : {
	recorded_commit : [Recorded(Str), Missing],
	file_paths : Set(Str),
	pages : Dict(Str, Page),
}

Page : {
	banner : [Banner(Str), NoBanner],
	ids : Set(Str),
	links : Set(Str),
}

Problem : [
	WrongCommit([Recorded(Str), Missing]),
	NoSearchIndex,
	NoPages,
	BannerWithoutCommit(Str),
	BrokenLink({ page : Str, link : Str }),
	BrokenAnchor({ page : Str, link : Str }),
]

main! : List(OsStr) => Try({}, _)
main! = |_args| {
	Env.set_cwd!("website")?
	nightly = Nightly.from_version_file(Path.utf8("main-docs-version.txt").read_utf8!()?)?

	Cmd.call!("roc", ["build", "build_website.roc"])?
	Cmd.call!("./build_website", ["--roc=roc", "--main-docs-only"])?

	problems = find_problems(read_docs!("build/docs/main")?, nightly.commit())
	for problem in problems {
		Stdout.line!(describe(problem, nightly.commit()))?
	}

	if problems.is_empty() {
		Stdout.line!("Main docs look good")
	} else {
		Stderr.line!("${problems.len().to_str()} problems in the main docs")?
		Err(Exit(1))
	}
}

read_docs! : Path => Try(Docs, _)
read_docs! = |docs_dir| {
	var $file_paths = Set.empty()
	var $pages = Dict.empty()
	for file in find_files!(docs_dir)? {
		url_path = file.display().replace_first("${docs_dir.display()}/", docs_url_path)
		$file_paths = $file_paths.insert(url_path)
		if url_path.ends_with("/index.html") {
			$pages = $pages.insert(url_path.drop_suffix("index.html"), parse_page(file.read_utf8!()?))
		}
	}

	commit_file = docs_dir.join("roc-commit.txt")
	recorded_commit = if (commit_file.is_file!()?) Recorded(commit_file.read_utf8!()?.trim()) else Missing
	Ok({ recorded_commit, file_paths: $file_paths, pages: $pages })
}

## Every file under `dir`, at any depth. Symlinks are not followed.
find_files! : Path => Try(List(Path), _)
find_files! = |dir| {
	var $files = []
	for path in dir.list!()? {
		match path.type!()? {
			IsDir => {
				$files = $files.concat(find_files!(path)?)
			}
			IsFile => {
				$files = $files.append(path)
			}
			IsSymLink | IsOther => {}
		}
	}
	Ok($files)
}

## Reads the parts of a generated page that the checks need. Relies on the docs
## generator quoting attributes with `"` and escaping `<` and `>` outside of scripts.
parse_page : Str -> Page
parse_page = |html| {
	var $ids = Set.empty()
	var $links = Set.empty()
	var $inside = Markup
	for chunk in html.split_on("<").drop_first(1) {
		match $inside {
			Script => if chunk.starts_with("/script") {
				$inside = Markup
			}
			Comment => if chunk.contains("-->") {
				$inside = Markup
			}
			Markup => if chunk.starts_with("!--") {
				if !chunk.contains("-->") {
					$inside = Comment
				}
			} else {
				tag = text_before(chunk, { delimiter: ">" })
				is_anchor = tag.starts_with("a ")
				for { name, value } in attributes(tag) {
					if name == "id" or (is_anchor and name == "name") {
						$ids = $ids.insert(value)
					} else if name == "src" or (name == "href" and (is_anchor or tag.starts_with("link "))) {
						$links = $links.insert(value)
					}
				}
				if tag == "script" or tag.starts_with("script ") {
					$inside = Script
				}
			}
		}
	}

	banner = match html.split_first("class=\"docs-version-banner\"") {
		Ok({ before: _, after }) => Banner(text_before(after, { delimiter: "</div>" }))
		Err(NotFound) => NoBanner
	}
	{ banner, ids: $ids, links: $links }
}

## All of the text if it does not contain the delimiter.
text_before : Str, { delimiter : Str } -> Str
text_before = |text, { delimiter }|
	match text.split_first(delimiter) {
		Ok({ before, after: _ }) => before
		Err(NotFound) => text
	}

## The non-empty attributes of a tag like `a class="x" href="y"`.
attributes : Str -> List({ name : Str, value : Str })
attributes = |tag|
	tag.split_on("\"").chunks_of(2).keep_oks(
		|pair|
			match pair {
				[before, value] if before.ends_with("=") and !value.is_empty() => {
					name = before.drop_suffix("=").replace_each("\n", " ").split_last(" ")?.after
					Ok({ name, value: unescape(value) })
				}
				_ => Err(NotFound)
			},
	)

unescape : Str -> Str
unescape = |text|
	if text.contains("&") {
		text
			.replace_each("&lt;", "<")
			.replace_each("&gt;", ">")
			.replace_each("&quot;", "\"")
			.replace_each("&#39;", "'")
			.replace_each("&amp;", "&")
	} else {
		text
	}

find_problems : Docs, Str -> List(Problem)
find_problems = |docs, commit| {
	var $problems = []
	if docs.recorded_commit != Recorded(commit) {
		$problems = $problems.append(WrongCommit(docs.recorded_commit))
	}
	if !docs.file_paths.contains("${docs_url_path}search-index.html") {
		$problems = $problems.append(NoSearchIndex)
	}
	if docs.pages.is_empty() {
		$problems = $problems.append(NoPages)
	}

	for (page_path, page) in docs.pages {
		names_commit = match page.banner {
			Banner(html) => html.contains("/commit/${commit}\"")
			NoBanner => False
		}
		if !names_commit {
			$problems = $problems.append(BannerWithoutCommit(page_path))
		}
		for link in page.links {
			match check_link(docs, { page: page_path, link }) {
				Ok({}) => {}
				Err(problem) => {
					$problems = $problems.append(problem)
				}
			}
		}
	}
	$problems
}

## Links that leave the main docs are not checked.
check_link : Docs, { page : Str, link : Str } -> Try({}, Problem)
check_link = |docs, { page, link }| {
	# The compiler links a module's mentions of itself to a missing anchor.
	is_self_mention = link.starts_with("#") and page == "${docs_url_path}${link.drop_prefix("#")}/"
	if is_self_mention or has_scheme_or_host(link) {
		return Ok({})
	}

	site : Url
	site = "https://www.roc-lang.org"
	not_a_url = |_| BrokenLink({ page, link })
	target = (site.resolve(page) ? not_a_url).resolve(link) ? not_a_url
	path = percent_decode(target.path())
	if !path.starts_with(docs_url_path) {
		return Ok({})
	}

	match docs.pages.get("${path.drop_suffix("/")}/") {
		Ok(target_page) =>
			match target.fragment() {
				Some(fragment) if !fragment.is_empty() and !target_page.ids.contains(percent_decode(fragment)) =>
					Err(BrokenAnchor({ page, link }))
				_ => Ok({})
			}
		Err(KeyNotFound) =>
			if (docs.file_paths.contains(path)) Ok({}) else Err(BrokenLink({ page, link }))
	}
}

has_scheme_or_host : Str -> Bool
has_scheme_or_host = |link|
	match link.split_first(":") {
		Ok({ before, after: _ }) => !before.contains("/") and !before.contains("#") and !before.contains("?")
		Err(NotFound) => link.starts_with("//")
	}

## Decodes part of a `Url`, which only has valid uppercase escapes like `%C3`.
percent_decode : Str -> Str
percent_decode = |text| {
	hex_value = |digit| if (digit <= '9') digit - '0' else digit - 'A' + 10
	var $bytes = []
	for (part, index) in text.split_on("%").map_with_index(|part, index| (part, index)) {
		$bytes = match part.to_utf8() {
			[high, low, .. as rest] if index > 0 => $bytes.append(hex_value(high) * 16 + hex_value(low)).concat(rest)
			bytes => $bytes.concat(bytes)
		}
	}
	Str.from_utf8_lossy($bytes)
}

describe : Problem, Str -> Str
describe = |problem, commit|
	match problem {
		WrongCommit(Recorded(actual)) => "docs were generated from commit ${actual}, expected ${commit}"
		WrongCommit(Missing) => "roc-commit.txt is missing, expected commit ${commit}"
		NoSearchIndex => "search-index.html is missing"
		NoPages => "no docs pages were generated"
		BannerWithoutCommit(page) => "${page}: banner does not name commit ${commit}"
		BrokenLink({ page, link }) => "${page}: broken link ${link}"
		BrokenAnchor({ page, link }) => "${page}: broken anchor ${link}"
	}

## Main docs for abc1234 that have a `List` page with the given links.
docs_with_links : Str -> Docs
docs_with_links = |links| {
	banner = "<div class=\"docs-version-banner\"><a href=\"https://github.com/roc-lang/roc/commit/abc1234\">x</a></div>"
	{
		recorded_commit: Recorded("abc1234"),
		file_paths: Set.from_list(["/docs/main/search-index.html", "/docs/main/styles.css"]),
		pages: Dict.from_list([
			("/docs/main/", parse_page("${banner}<a href=\"List/#List.map\">ok</a>")),
			("/docs/main/List/", parse_page("${banner}<h2 id=\"List.map\">map</h2><h2 id=\"…-operator\">…</h2>${links}")),
		]),
	}
}

## Resolving links, external links, and links outside of the main docs pass.
expect {
	links =
		\\<a href="../">page</a>
		\\<a href="../List">page without a slash</a>
		\\<a href="../styles.css?v=1">file</a>
		\\<a href="#…-operator">anchor</a>
		\\<a href="#%E2%80%A6-operator">escaped anchor</a>
		\\<a href="#List">known compiler bug</a>
		\\<a href="/examples">outside of the main docs</a>
		\\<a href="https://example.com/docs/main/Gone/">external</a>
		\\<a href="//example.com/docs/main/Gone/">external</a>
		\\<a href="mailto:a@example.com">email</a>
	find_problems(docs_with_links(links), "abc1234") == []
}

## Broken links and anchors are reported in page order.
expect {
	links =
		\\<a href="../Gone/">page</a>
		\\<a href="#nope">anchor</a>
		\\<a href="/docs/main/#List">anchor on another page</a>
		\\<script src="gone.js"></script>
		\\<a href="a b">not a URL</a>
	page = "/docs/main/List/"
	find_problems(docs_with_links(links), "abc1234") == [
		BrokenLink({ page, link: "../Gone/" }),
		BrokenAnchor({ page, link: "#nope" }),
		BrokenAnchor({ page, link: "/docs/main/#List" }),
		BrokenLink({ page, link: "gone.js" }),
		BrokenLink({ page, link: "a b" }),
	]
}

## Docs from another commit are reported, along with every banner that does not name it.
expect
	find_problems(docs_with_links(""), "def5678") == [
		WrongCommit(Recorded("abc1234")),
		BannerWithoutCommit("/docs/main/"),
		BannerWithoutCommit("/docs/main/List/"),
	]

## Missing output is reported.
expect {
	docs = { recorded_commit: Missing, file_paths: Set.empty(), pages: Dict.empty() }
	find_problems(docs, "abc1234") == [WrongCommit(Missing), NoSearchIndex, NoPages]
}

## A page without a banner does not name the commit.
expect {
	docs = docs_with_links("")
	without_banner = { ..docs, pages: docs.pages.insert("/docs/main/", parse_page("")) }
	find_problems(without_banner, "abc1234") == [BannerWithoutCommit("/docs/main/")]
}

## Ids and links are read from tags, but not from scripts and comments.
expect {
	page = parse_page(
		\\<link rel="stylesheet" href="a.css"/>
		\\<script defer
		\\src="b.js"></script>
		\\<a name="c" href="?d&amp;e">f</a>
		\\<input name="not-an-id">
		\\<script>"<a href=\"no\">"</script>
		\\<!-- <a href="no">
		\\<a href="no"> -->
		\\<h1 class="g" id="h">i</h1>
	)
	page == {
		banner: NoBanner,
		ids: Set.from_list(["c", "h"]),
		links: Set.from_list(["a.css", "b.js", "?d&e"]),
	}
}

## Every kind of problem has a readable message.
expect {
	page = "/docs/main/List/"
	problems = [
		WrongCommit(Recorded("abc1234")),
		WrongCommit(Missing),
		NoSearchIndex,
		NoPages,
		BannerWithoutCommit(page),
		BrokenLink({ page, link: "../Gone/" }),
		BrokenAnchor({ page, link: "#nope" }),
	]

	actual = Str.join_with(problems.map(|problem| describe(problem, "def5678")), "\n")

	expected =
		\\docs were generated from commit abc1234, expected def5678
		\\roc-commit.txt is missing, expected commit def5678
		\\search-index.html is missing
		\\no docs pages were generated
		\\/docs/main/List/: banner does not name commit def5678
		\\/docs/main/List/: broken link ../Gone/
		\\/docs/main/List/: broken anchor #nope

	actual == expected
}
