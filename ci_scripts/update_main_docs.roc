app [main!] {
	http: "https://github.com/roc-lang/http/releases/download/2.0.0/6ZUwqYhCS8PU9Mo6MF7oV82ET2o7KYb57CLKDq4cq4sS.tar.zst",
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import http.Request
import pf.Env
import pf.Http
import pf.OsStr
import pf.Path
import pf.Stdout
import Nightly

# Pins the newest Roc nightly in website/main-docs-version.txt, which builds /docs/main/.
# Prints the new nightly if the pin changed, and nothing otherwise.
#
# Usage, from the repository root: roc ci_scripts/update_main_docs.roc
#
# Runs with the website's pinned compiler, so the app header does not pin another.

releases_url = "https://api.github.com/repos/roc-lang/nightlies/releases?per_page=30"

# The website deploys on Linux; local builds are mostly on Apple Silicon.
required_targets = ["linux_x86_64", "macos_apple_silicon"]

## The fields used from GitHub's release API.
Release : {
	tag_name : Str,
	draft : Bool,
	published_at : Str,
	assets : List({ name : Str }),
}

main! : List(OsStr) => Try({}, _)
main! = |_args| {
	version_file = Path.utf8("website/main-docs-version.txt")
	contents = version_file.read_utf8!()?
	pinned = Nightly.from_version_file(contents)?
	newest = newest_nightly(fetch_releases!()?)?

	if newest == pinned {
		Ok({})
	} else {
		version_file.write_utf8!(newest.pin_in_version_file(contents))?
		Stdout.line!(newest.to_tag())
	}
}

fetch_releases! : () => Try(List(Release), _)
fetch_releases! = || {
	request = Request.from_method(GET).with_uri(releases_url).add_header("Accept", "application/vnd.github+json")
	# The token only raises GitHub's rate limit.
	authorized = match Env.var_str!("GITHUB_TOKEN") {
		Ok(token) if !token.is_empty() => request.add_header("Authorization", "Bearer ${token}")
		Ok(_) | Err(VarNotFound(_)) => request
		Err(err) => Err(err)?
	}

	response = Http.send!(authorized, {})?
	if response.status() == 200 {
		Http.decode_json_response(response)
	} else {
		Err(FetchingReleasesFailed({ status: response.status(), body: Str.from_utf8_lossy(response.body()) }))
	}
}

## The most recently published nightly that has an archive for every required target.
newest_nightly : List(Release) -> Try(Nightly, [NoUsableNightly, BadPublishedAt(Str)])
newest_nightly = |releases| {
	var $usable = []
	for release in releases {
		match Nightly.from_tag(release.tag_name) {
			Ok(nightly) if !release.draft and has_required_archives(release, nightly) => {
				$usable = $usable.append({ nightly, published: publish_order(release.published_at)? })
			}
			_ => {}
		}
	}

	newest = $usable.sort_by(|candidate| candidate.published).last() ? |_| NoUsableNightly
	Ok(newest.nightly)
}

has_required_archives : Release, Nightly -> Bool
has_required_archives = |release, nightly|
	required_targets.all(
		|target| release.assets.any(|asset| asset.name == nightly.archive_name(target)),
	)

## Turns a timestamp like `2026-12-31T17:52:21Z` into a number that sorts by time.
publish_order : Str -> Try(U64, [BadPublishedAt(Str)])
publish_order = |timestamp| {
	digits = timestamp.to_utf8().keep_if(|byte| byte >= '0' and byte <= '9')
	if digits.len() == 14 {
		U64.from_str(Str.from_utf8_lossy(digits)).map_err(|_| BadPublishedAt(timestamp))
	} else {
		Err(BadPublishedAt(timestamp))
	}
}

test_release : { tag : Str, published_at : Str, archives : List(Str) } -> Release
test_release = |{ tag, published_at, archives }| {
	tag_name: tag,
	draft: False,
	published_at,
	assets: archives.map(|target| { name: "roc_nightly-${target}-${tag.drop_prefix("nightly-")}.tar.gz" }),
}

## The newest complete nightly is chosen, not a variant, a draft, or one with missing archives.
expect {
	draft = test_release({ tag: "nightly-2026-12-31-eeeeeee", published_at: "2026-12-31T18:00:00Z", archives: required_targets })
	releases = [
		test_release({ tag: "nightly-2026-12-31-ccccccc-safe", published_at: "2026-12-31T19:00:00Z", archives: required_targets }),
		test_release({ tag: "nightly-2026-12-31-ddddddd", published_at: "2026-12-31T18:00:00Z", archives: ["linux_x86_64"] }),
		{ ..draft, draft: True },
		test_release({ tag: "nightly-2026-12-30-aaaaaaa", published_at: "2026-12-30T17:00:00Z", archives: required_targets }),
		test_release({ tag: "nightly-2026-12-30-bbbbbbb", published_at: "2026-12-30T18:00:00Z", archives: required_targets }),
	]
	newest_nightly(releases)?.to_tag() == "nightly-2026-12-30-bbbbbbb"
}

## Having no usable nightly is an error.
expect newest_nightly([]) == Err(NoUsableNightly)

## A timestamp in another format is refused, because it could sort wrongly.
expect publish_order("2026-12-31T17:52:21.123Z") == Err(BadPublishedAt("2026-12-31T17:52:21.123Z"))

## GitHub's other release fields are ignored when decoding.
expect {
	releases : List(Release)
	releases = Json.parse("[{\"id\":1,\"tag_name\":\"a\",\"draft\":false,\"author\":{\"id\":2},\"published_at\":\"b\",\"assets\":[{\"name\":\"c\",\"size\":3}]}]")?
	releases == [{ tag_name: "a", draft: False, published_at: "b", assets: [{ name: "c" }] }]
}
