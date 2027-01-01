app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
	roc: "0.1.0",
}

import pf.Cmd
import pf.Env
import pf.OsStr
import pf.Path
import pf.Stdout
import pf.System
import pf.Utc
import "./build_website.roc" as script : Str

# Run from website/ with `roc build_website.roc`.
# The compiler is pinned by the `roc:` field in the app header above, which
# is read back out of `script` at runtime. Pass --roc=/path/to/roc to use a
# local build.
#
# /docs/main/ is built with the nightly in main-docs-version.txt instead. Pass
# --docs-roc=/path/to/roc to use a local build for it, and
# --roc-src=/path/to/roc/source when its source cannot be derived.

cache_marker_path = ".cache/site.millis"

docs_search_patch = "tools/docs-search-0.1.0.patch"

latest_stable_tag = "alpha4-rolling"

# Stable releases whose docs are published at /docs/<version>/; the last one is
# also published at /docs/stable/, the canonical URL of every docs version.
stable_releases_path = "stable-releases.txt"

# The nightly whose builtin docs and language reference are published at /docs/main/.
main_docs_version_path = "main-docs-version.txt"

binaryen_version = "version_130"

binaryen_dir = ".cache/binaryen-version_130"

binaryen_archive_path = ".cache/binaryen-version_130-node.tar.gz"

binaryen_wasm_opt_path = ".cache/binaryen-version_130/wasm-opt.js"

binaryen_wasm_opt_module_path = ".cache/binaryen-version_130/wasm-opt.wasm"

source_code_pro_commit = "803b7e23ec97ae58b6232ea76519a76d428ba268"

source_code_pro_font_path = "build/fonts/source-code-pro/SourceCodePro-Regular.ttf.woff2"

source_code_pro_font_url = "https://raw.githubusercontent.com/adobe-fonts/source-code-pro/${source_code_pro_commit}/WOFF2/TTF/SourceCodePro-Regular.ttf.woff2"

CompilerInfo : {
	bin : Str,
	src_dir : Str,
	managed : Bool,
	version : Str,
}

main! : List(OsStr) => Try({}, _)
main! = |raw_args| {
	# The platform passes only the arguments, without the program name.
	args = raw_args.map(OsStr.display)
	use_cache = args.any(|arg| arg == "--cache")
	use_minify = args.any(|arg| arg == "--minify")
	examples_only = args.any(|arg| arg == "--examples-only")
	main_docs_only = args.any(|arg| arg == "--main-docs-only")
	compiler = resolve_compiler!(args)?
	docs_compiler = resolve_docs_compiler!(args)?

	cwd = Env.cwd!()?.display()
	if !cwd.ends_with("/website") {
		Err(RunFromWebsiteDirectory(cwd))?
	} else {}

	if examples_only {
		build_examples_only!(compiler)?
	} else if main_docs_only {
		build_main_docs_only!(compiler, docs_compiler)?
	} else if use_cache {
		path(".cache").create_all!() ?? {}
		build_with_cache!(compiler, docs_compiler)?
	} else {
		full_clean_build!(compiler, docs_compiler)?
	}

	if use_minify {
		minify_build_assets!()?
	} else {}

	Stdout.line!("Website built in dir 'website/build'.")?
	Ok({})
}

build_examples_only! : CompilerInfo => Try({}, _)
build_examples_only! = |compiler| {
	path("build").delete_all!() ?? {}
	run!("cp", ["-r", "public", "build"])?
	optimize_compiler_wasm!()?
	ensure_examples_present!(compiler)?
	generate_site!(compiler.bin)
}

# Builds only what /docs/main/ needs, to test a new docs nightly.
build_main_docs_only! : CompilerInfo, CompilerInfo => Try({}, _)
build_main_docs_only! = |compiler, docs_compiler| {
	path(".cache").create_all!()?
	path("build").delete_all!() ?? {}
	run!("cp", ["-r", "public", "build"])?
	if compiler.managed {
		ensure_pinned_compiler_downloaded!(compiler)?
	} else {}
	# The docs header is copied from the generated community page.
	run!(compiler.bin, ["build", "static_site_gen.roc"])?
	run!("./static_site_gen", ["content", "build"])?

	# Version markers link main docs pages to their stable counterparts.
	latest = read_stable_releases!()?.last()?
	path("build/docs").create_all!()?
	copy_stable_docs!([latest])?
	run!("cp", ["-R", "build/docs/${latest}", "build/docs/stable"])?

	generate_builtins_docs!(docs_compiler)?
	patch_builtins_html!("build/docs/main", "main")?
	run!("python3", ["search.py", "build/faq.html", "build/docs/main/search-index.html"])?
	run!("python3", ["docs_versions.py", "build", latest])
}

full_clean_build! : CompilerInfo, CompilerInfo => Try({}, _)
full_clean_build! = |compiler, docs_compiler| {
	path("build").delete_all!() ?? {}
	path("content/examples").delete_all!() ?? {}
	path("examples-main").delete_all!() ?? {}

	run!("cp", ["-r", "public", "build"])?
	optimize_compiler_wasm!()?
	ensure_examples_present!(compiler)?
	ensure_fonts_present!()?
	ensure_repl_present!()?
	ensure_builtins_present!(docs_compiler)?
	generate_site!(compiler.bin)?
	finish_docs!()?
	path(".cache").create_all!() ?? {}
	write_cache_millis!(cache_marker_path)?

	Ok({})
}

build_with_cache! : CompilerInfo, CompilerInfo => Try({}, _)
build_with_cache! = |compiler, docs_compiler| {
	path("build").create_all!() ?? {}

	last_build_millis = read_cache_millis!(cache_marker_path) ?? 0
	latest_docs_build_millis = max_mtime_in_dirs_millis!(["build_website.roc", docs_search_patch, main_docs_version_path]) ?? 0
	docs_build_changed = latest_docs_build_millis > last_build_millis

	if docs_build_changed {
		path("build/docs/main").delete_all!() ?? {}
	} else {}

	ensure_examples_present!(compiler)?
	ensure_fonts_present!()?
	ensure_repl_present!()?
	ensure_builtins_present!(docs_compiler)?

	latest_content_millis = max_mtime_in_dirs_millis!(["content"]) ?? 0
	latest_public_millis = max_mtime_in_dirs_millis!(["public"]) ?? 0
	latest_generator_millis = max_mtime_in_dirs_millis!(["static_site_gen.roc"]) ?? 0

	content_changed = latest_content_millis > last_build_millis
	public_changed = latest_public_millis > last_build_millis
	generator_changed = latest_generator_millis > last_build_millis

	if content_changed or public_changed or generator_changed or docs_build_changed {
		if public_changed {
			run!("cp", ["-r", "public/.", "build/"])?
		} else {}

		if content_changed or generator_changed or docs_build_changed {
			generate_site!(compiler.bin)?
		} else {
			Stdout.line!("Content and generator unchanged; skipping static site generation.")?
		}

		write_cache_millis!(cache_marker_path)?
	} else {
		Stdout.line!("No content, public asset, generator, or docs build changes detected.")?
	}

	finish_docs!()?
	optimize_compiler_wasm!()?

	Ok({})
}

# Adds the website's header, search content, and version markers to the builtin
# docs of main and of every stable release.
finish_docs! : () => Try({}, _)
finish_docs! = || {
	releases = read_stable_releases!()?
	latest = releases.last()?
	patch_docs_dirs!(["main"].concat(releases).concat(["stable"]), latest)?
	run!("python3", ["docs_versions.py", "build", latest])
}

patch_docs_dirs! : List(Str), Str => Try({}, _)
patch_docs_dirs! = |directories, latest|
	match directories {
		[] => Ok({})
		[first, .. as rest] => {
			release = if first == "stable" { latest } else { first }
			patch_builtins_html!("build/docs/${first}", release)?
			index_website_search!("build/docs/${first}/search-index.html")?
			patch_docs_dirs!(rest, latest)
		}
	}

index_website_search! : Str => Try({}, _)
index_website_search! = |index_path| {
	if path(index_path).is_file!()? {
		run!("python3", ["examples.py", "search", "examples.json", "content/examples", "build/examples", index_path])?
		run!("python3", ["search.py", "build/faq.html", index_path])
	} else {
		Stdout.line!("Website search requires a compiler with prose-search support; ${index_path} only searches API names.")
	}
}

read_stable_releases! : () => Try(List(Str), _)
read_stable_releases! = || read_version_file!(stable_releases_path)

# One version per line; blank lines and # comments are ignored.
read_version_file! : Str => Try(List(Str), _)
read_version_file! = |file_path| {
	lines = path(file_path).read_utf8!()?.split_on("\n").map(|line| line.trim())
	versions = lines.keep_if(|line| !line.is_empty() and !line.starts_with("#"))
	if versions.is_empty() {
		Err(NoVersions(file_path))
	} else {
		Ok(versions)
	}
}

generate_site! : Str => Try({}, _)
generate_site! = |roc_bin| {
	run!(roc_bin, ["build", "static_site_gen.roc"])?
	run!("./static_site_gen", ["content", "build"])?
	run!("python3", ["examples.py", "links", "examples.json", "build/examples"])?
	run!("python3", ["examples.py", "images", "examples.json", "content/examples", "build/examples"])?
	run!("python3", ["examples.py", "versions", "examples.json", ".cache/examples-versions.tsv", "build/examples"])?
	add_github_links_to_examples!()
}

minify_build_assets! : () => Try({}, _)
minify_build_assets! = || {
	minify_build_asset!("build/compiler.js")?
	minify_build_asset!("build/site.css")?
	minify_html_assets!(list_matching_files!("build", ".html")?)
}

minify_html_assets! : List(Str) => Try({}, _)
minify_html_assets! = |paths|
	match paths {
		[] => Ok({})
		[first, .. as rest] => {
			minify_html_asset!(first)?
			minify_html_assets!(rest)
		}
	}

minify_build_asset! : Str => Try({}, _)
minify_build_asset! = |file_path| {
	tmp_path = "${file_path}.min"
	path(tmp_path).delete!() ?? {}
	run!("minify", ["-o", tmp_path, file_path])?
	path(tmp_path).rename!(path(file_path))
}

minify_html_asset! : Str => Try({}, _)
minify_html_asset! = |file_path| {
	tmp_path = "${file_path}.min"
	path(tmp_path).delete!() ?? {}
	# Generated docs use invisible bang comments as soft-navigation stream markers.
	run!("minify", ["--html-keep-comments", "-o", tmp_path, file_path])?
	path(tmp_path).rename!(path(file_path))
}

ensure_binaryen_present! : () => Try({}, _)
ensure_binaryen_present! = || {
	wasm_opt_js_exists = path(binaryen_wasm_opt_path).is_file!()?
	wasm_opt_module_exists = path(binaryen_wasm_opt_module_path).is_file!()?

	if wasm_opt_js_exists and wasm_opt_module_exists {
		Ok({})
	} else {
		path(".cache").create_all!() ?? {}
		path(binaryen_dir).delete_all!() ?? {}
		path(binaryen_archive_path).delete!() ?? {}
		run!(
			"curl",
			[
				"-fsSL",
				"-o",
				binaryen_archive_path,
				"https://github.com/WebAssembly/binaryen/releases/download/${binaryen_version}/binaryen-${binaryen_version}-node.tar.gz",
			],
		)?
		run!("tar", ["-xzf", binaryen_archive_path, "-C", ".cache"])?
		path(binaryen_archive_path).delete!() ?? {}
		Ok({})
	}
}

optimize_compiler_wasm! : () => Try({}, _)
optimize_compiler_wasm! = || {
	ensure_binaryen_present!()?
	run!("node", ["../ci_scripts/prepare_compiler_wasm.mjs", binaryen_wasm_opt_path])
}

ensure_examples_present! : CompilerInfo => Try({}, _)
ensure_examples_present! = |compiler| {
	if compiler.managed {
		ensure_pinned_compiler_downloaded!(compiler)?
	} else if !path(compiler.bin).is_file!()? {
		Err(LocalRocBinaryNotFound(compiler.bin))?
	} else {}

	run!("bash", ["prepare_examples.sh", compiler.bin])
}

ensure_fonts_present! : () => Try({}, _)
ensure_fonts_present! = || {
	# Checks for the newest font, so cached builds with older fonts are refreshed.
	if !path("build/fonts/lato-v23-latin/lato-v23-latin-700.woff2").exists!()? {
		design_assets_commit = "3e08b9e49b02c5b2457f10bd3968fad0d04a67d5"
		design_assets_tarfile = "roc-lang-design-assets-3e08b9e.tar.gz"
		design_assets_dir = "roc-lang-design-assets-3e08b9e"

		run!("curl", ["-fLJO", "https://github.com/roc-lang/design-assets/tarball/${design_assets_commit}"])?
		run!("tar", ["-xzf", design_assets_tarfile])?
		path("build/fonts").delete_all!() ?? {}
		run!("mv", ["${design_assets_dir}/fonts", "build/fonts"])?
		path(design_assets_dir).delete_all!() ?? {}
		path(design_assets_tarfile).delete!() ?? {}
	} else {}

	if path(source_code_pro_font_path).exists!()? {
		Ok({})
	} else {
		tmp_path = "${source_code_pro_font_path}.download"
		path("build/fonts/source-code-pro").create_all!()?
		path(tmp_path).delete!() ?? {}
		run!("curl", ["-fL", "-o", tmp_path, source_code_pro_font_url])?
		path(tmp_path).rename!(path(source_code_pro_font_path))
	}
}

ensure_repl_present! : () => Try({}, _)
ensure_repl_present! = || {
	if path("build/repl").is_dir!()? {
		Ok({})
	} else {
		repl_tarfile = "roc_repl_wasm.tar.gz"
		path(repl_tarfile).delete!() ?? {}
		run!("curl", ["-fLJO", "https://github.com/roc-lang/roc/releases/download/${latest_stable_tag}/${repl_tarfile}"])?
		path("build/repl").create_all!()?
		run!("tar", ["-xzf", repl_tarfile, "-C", "build/repl"])?
		path(repl_tarfile).delete!() ?? {}
		Ok({})
	}
}

ensure_builtins_present! : CompilerInfo => Try({}, _)
ensure_builtins_present! = |docs_compiler| {
	path("build/docs").create_all!() ?? {}
	ensure_release_docs!("alpha3", "alpha3-rolling")?
	ensure_release_docs!("alpha4", "alpha4-rolling")?
	releases = read_stable_releases!()?
	copy_stable_docs!(releases)?
	latest = releases.last()?
	path("build/docs/stable").delete_all!() ?? {}
	run!("cp", ["-R", "build/docs/${latest}", "build/docs/stable"])?

	if path("build/docs/main").is_dir!()? {
		Ok({})
	} else {
		generate_builtins_docs!(docs_compiler)
	}
}

ensure_release_docs! : Str, Str => Try({}, _)
ensure_release_docs! = |directory, release_tag| {
	output_dir = "build/docs/${directory}"
	if path(output_dir).is_dir!()? {
		Ok({})
	} else {
		tarfile = "${directory}-docs.tar.gz"
		path(tarfile).delete!() ?? {}
		run!("curl", ["-fL", "-o", tarfile, "https://github.com/roc-lang/roc/releases/download/${release_tag}/docs.tar.gz"])?
		path(output_dir).create_all!()?
		run!("tar", ["-xzf", tarfile, "-C", output_dir, "--strip-components=1"])?
		path(tarfile).delete!()?
		Ok({})
	}
}

# Pristine generated docs stay in .cache; each build patches a fresh copy.
copy_stable_docs! : List(Str) => Try({}, _)
copy_stable_docs! = |releases|
	match releases {
		[] => Ok({})
		[version, .. as rest] => {
			ensure_stable_docs_generated!(version)?
			path("build/docs/${version}").delete_all!() ?? {}
			run!("cp", ["-R", ".cache/docs/${version}", "build/docs/${version}"])?
			if version == "0.1.0" {
				patch_docs_search!("build/docs/${version}", [])?
			} else {}
			copy_stable_docs!(rest)
		}
	}

# Stable releases don't ship docs.tar.gz. Download the archive uploaded to this
# repository's docs-<version> release, or else generate the docs with the
# release's own compiler and source.
ensure_stable_docs_generated! : Str => Try({}, _)
ensure_stable_docs_generated! = |version| {
	output_dir = ".cache/docs/${version}"
	if path(output_dir).is_dir!()? {
		Ok({})
	} else {
		match download_stable_docs!(version, output_dir) {
			Ok({}) => Ok({})
			Err(_) => {
				Stdout.line!("No uploaded docs archive for Roc ${version}; generating the docs.")?
				generate_stable_docs!(version, output_dir)
			}
		}
	}
}

download_stable_docs! : Str, Str => Try({}, _)
download_stable_docs! = |version, output_dir| {
	tarfile = ".cache/docs-${version}.tar.gz"
	tmp_dir = "${output_dir}.tmp"
	path(tarfile).delete!() ?? {}
	path(tmp_dir).delete_all!() ?? {}
	run!("curl", ["-fsSL", "-o", tarfile, "https://github.com/roc-lang/www.roc-lang.org/releases/download/docs-${version}/docs-${version}.tar.gz"])?
	path(tmp_dir).create_all!()?
	run!("tar", ["-xzf", tarfile, "-C", tmp_dir, "--strip-components=1"])?
	path(tarfile).delete!()?
	path(tmp_dir).rename!(path(output_dir))
}

generate_stable_docs! : Str, Str => Try({}, _)
generate_stable_docs! = |version, output_dir| {
	release_dir = ".cache/roc-${version}"
	compiler_archive = "roc-${detect_platform!()?}-${version}.tar.gz"
	download_release_archive!(version, compiler_archive, "${release_dir}/compiler")?
	download_release_archive!(version, "roc-source-${version}.tar.gz", "${release_dir}/source")?

	tmp_dir = "${output_dir}.tmp"
	path(tmp_dir).delete_all!() ?? {}
	roc_bin = "${release_dir}/compiler/roc"
	src_dir = "${release_dir}/source"
	search_config = "${src_dir}/docs/search.tsv"
	search_args = if path(search_config).is_file!()? {
		# The 0.1.0 search.tsv points at a stale anchor for the `!` operator heading.
		replace_all_in_file!(search_config, "#-not\t", "#-boolnot\t")?
		["--search-config=${search_config}"]
	} else {
		[]
	}
	match run_builtins_docs!(roc_bin, src_dir, tmp_dir, search_args) {
		Ok({}) => {}
		Err(_) if !search_args.is_empty() => {
			# A release's search config can name an anchor its own docs lack.
			Stdout.line!("Generating Roc ${version} docs without its curated search terms.")?
			path(tmp_dir).delete_all!() ?? {}
			run_builtins_docs!(roc_bin, src_dir, tmp_dir, [])?
		}
		Err(err) => Err(err)?
	}
	path(tmp_dir).rename!(path(output_dir))?
	path(release_dir).delete_all!() ?? {}
	Ok({})
}

download_release_archive! : Str, Str, Str => Try({}, _)
download_release_archive! = |version, asset_name, destination| {
	tarfile = ".cache/${asset_name}"
	path(destination).delete_all!() ?? {}
	path(tarfile).delete!() ?? {}
	run!("curl", ["-fsSL", "-o", tarfile, "https://github.com/roc-lang/roc/releases/download/${version}/${asset_name}"])?
	path(destination).create_all!()?
	run!("tar", ["-xzf", tarfile, "-C", destination, "--strip-components=1"])?
	path(tarfile).delete!()
}

resolve_compiler! : List(Str) => Try(CompilerInfo, _)
resolve_compiler! = |args| {
	version = extract_roc_version(script)?

	match get_flag_value(args, "--roc=") {
		Ok(bin) => Ok({ bin, src_dir: ".cache/${version}/source", managed: Bool.False, version })
		Err(_) => Ok(pinned_compiler(version))
	}
}

resolve_docs_compiler! : List(Str) => Try(CompilerInfo, _)
resolve_docs_compiler! = |args| {
	version = read_version_file!(main_docs_version_path)?.last()?

	match get_flag_value(args, "--docs-roc=") {
		Ok(bin) => {
			match get_flag_value(args, "--roc-src=") {
				Ok(src_dir) => Ok({ bin, src_dir, managed: Bool.False, version })
				Err(_) =>
					match bin.split_first("/zig-out/bin/roc") {
						Ok({ before, after: _ }) => Ok({ bin, src_dir: before, managed: Bool.False, version })
						Err(_) => Err(PassRocSrcFor(bin))
					}
			}
		}

		Err(_) => Ok(pinned_compiler(version))
	}
}

# A release or nightly that the build downloads itself.
pinned_compiler : Str -> CompilerInfo
pinned_compiler = |version| {
	compiler_dir = ".cache/${version}"
	{
		bin: "${compiler_dir}/roc",
		src_dir: "${compiler_dir}/source",
		managed: Bool.True,
		version,
	}
}

extract_roc_version : Str -> Try(Str, _)
extract_roc_version = |source| {
	after_prefix = source.split_first("roc: \"")?
	before_quote = after_prefix.after.split_first("\"")?
	Ok(before_quote.before)
}

get_flag_value : List(Str), Str -> Try(Str, [NotFound])
get_flag_value = |args, prefix|
	match args {
		[] => Err(NotFound)
		[first, .. as rest] =>
			if first.starts_with(prefix) {
				match first.split_first(prefix) {
					Ok({ before: _, after }) => Ok(after)
					Err(_) => get_flag_value(rest, prefix)
				}
			} else {
				get_flag_value(rest, prefix)
			}
	}

ensure_compiler_ready! : CompilerInfo => Try({}, _)
ensure_compiler_ready! = |compiler| {
	if compiler.managed {
		ensure_pinned_compiler_downloaded!(compiler)?
		ensure_roc_source_at_compiler_commit!(compiler)
	} else {
		if !path(compiler.bin).is_file!()? {
			Err(LocalRocBinaryNotFound(compiler.bin))?
		} else {}

		langref_path = "${compiler.src_dir}/docs/langref"
		if !path(langref_path).is_dir!()? {
			Err(LocalRocSourceNotFound(langref_path))?
		} else {}

		Ok({})
	}
}

generate_builtins_docs! : CompilerInfo => Try({}, _)
generate_builtins_docs! = |compiler| {
	ensure_compiler_ready!(compiler)?

	search_config = "${compiler.src_dir}/docs/search.tsv"
	# The 0.1.0 search.tsv points at a stale anchor for the `!` operator heading.
	if compiler.managed and path(search_config).is_file!()? {
		replace_all_in_file!(search_config, "#-not\t", "#-boolnot\t")?
	} else {}
	search_args = if path(search_config).is_file!()? {
		["--search-config=${search_config}"]
	} else {
		[]
	}
	# Only publish the directory once generation and patching have both succeeded.
	# Cached builds use the presence of build/docs/main to skip this step.
	output_dir = "build/docs/main.pending"
	path(output_dir).delete_all!() ?? {}
	run_builtins_docs!(compiler.bin, compiler.src_dir, output_dir, search_args)?
	# A newer compiler may have changed, or may already include, the patched scripts.
	match patch_docs_search!(output_dir, ["--dry-run"]) {
		Ok({}) => patch_docs_search!(output_dir, [])?
		Err(_) => Stdout.line!("Skipping ${docs_search_patch}: it does not apply to these docs.")?
	}
	# docs_versions.py shows this commit on every main docs page.
	path("${output_dir}/roc-commit.txt").write_utf8!(compiler_commit_sha!(compiler.bin)?)?
	path(output_dir).rename!(path("build/docs/main"))
}

# The compiler reads the language reference from docs/langref.
run_builtins_docs! : Str, Str, Str, List(Str) => Try({}, _)
run_builtins_docs! = |roc_bin, src_dir, output_dir, search_args| {
	path(output_dir).create_all!()?
	path("docs/langref").delete_all!() ?? {}
	path("docs/langref").create_all!()?
	run!("cp", ["-R", "${src_dir}/docs/langref/.", "docs/langref"])?
	result = run!(
		roc_bin,
		[
			"docs",
			"--builtins",
			"--output=${output_dir}",
			"--with-lang-ref",
		].concat(search_args),
	)
	path("docs").delete_all!()?
	result
}

# Speeds up the search of docs generated by Roc 0.1.0. Must run on a pristine copy.
patch_docs_search! : Str, List(Str) => Try({}, _)
patch_docs_search! = |docs_dir, extra_args| {
	patch_file = Env.cwd!()?.join(docs_search_patch).display()
	run!("patch", ["-f", "-F", "0", "-p1", "-d", docs_dir, "-i", patch_file].concat(extra_args))
}

ensure_pinned_compiler_downloaded! : CompilerInfo => Try({}, _)
ensure_pinned_compiler_downloaded! = |compiler| {
	if path(compiler.bin).is_file!()? {
		Ok({})
	} else {
		target_platform = detect_platform!()?
		is_nightly = compiler.version.starts_with("nightly-")
		version_suffix =
			match compiler.version.split_first("nightly-") {
				Ok({ before: _, after }) => after
				Err(_) => compiler.version
			}
		asset_name =
			if is_nightly {
				"roc_nightly-${target_platform}-${version_suffix}.tar.gz"
			} else {
				"roc-${target_platform}-${version_suffix}.tar.gz"
			}
		download_url =
			if is_nightly {
				"https://github.com/roc-lang/nightlies/releases/download/${compiler.version}/${asset_name}"
			} else {
				"https://github.com/roc-lang/roc/releases/download/${compiler.version}/${asset_name}"
			}
		tarfile = ".cache/${asset_name}"
		compiler_dir = ".cache/${compiler.version}"

		path(".cache").create_all!()?
		path(compiler_dir).delete_all!() ?? {}
		path(tarfile).delete!() ?? {}
		run!("curl", ["-fsSL", "-o", tarfile, download_url])?
		path(compiler_dir).create_all!()?
		run!("tar", ["-xzf", tarfile, "-C", compiler_dir, "--strip-components=1"])?
		path(tarfile).delete!()?
		Ok({})
	}
}

ensure_roc_source_at_compiler_commit! : CompilerInfo => Try({}, _)
ensure_roc_source_at_compiler_commit! = |compiler| {
	langref_path = "${compiler.src_dir}/docs/langref"
	if path(langref_path).is_dir!()? {
		Ok({})
	} else {
		is_nightly = compiler.version.starts_with("nightly-")
		source_id =
			if is_nightly { compiler_commit_sha!(compiler.bin)? } else { compiler.version }
		source_url =
			if is_nightly {
				"https://github.com/roc-lang/roc/archive/${source_id}.tar.gz"
			} else {
				"https://github.com/roc-lang/roc/releases/download/${source_id}/roc-source-${source_id}.tar.gz"
			}
		tarfile = ".cache/roc-src-${source_id}.tar.gz"
		path(tarfile).delete!() ?? {}
		path(compiler.src_dir).delete_all!() ?? {}
		run!("curl", ["-fsSL", "-o", tarfile, source_url])?
		path(compiler.src_dir).create_all!()?
		run!("tar", ["-xzf", tarfile, "-C", compiler.src_dir, "--strip-components=1"])?
		path(tarfile).delete!()?
		Ok({})
	}
}

compiler_commit_sha! : Str => Try(Str, _)
compiler_commit_sha! = |roc_bin| {
	version_output = Cmd.capture!(OsStr.from_str(roc_bin), [OsStr.from_str("version")])?.trim()
	match version_output.split_on("-").last() {
		Ok(commit) if !commit.is_empty() => Ok(commit)
		_ => Err(CannotParseCompilerCommit(version_output))
	}
}

detect_platform! : () => Try(Str, _)
detect_platform! = || {
	target = System.target!()
	match (target.os(), target.arch()) {
		(MacOS(_), Arm64) => Ok("macos_apple_silicon")
		(MacOS(_), X64) => Ok("macos_x86_64")
		(Linux(_), X64) => Ok("linux_x86_64")
		(Linux(_), Arm64) => Ok("linux_arm64")
		_ => Err(UnsupportedPlatform(Str.inspect(target)))
	}
}

patch_builtins_html! : Str, Str => Try({}, _)
patch_builtins_html! = |docs_dir, release| {
	index_paths = list_matching_files!(docs_dir, "/index.html")?
	if index_paths.is_empty() {
		Err(NoGeneratedDocsIndexes)?
	} else {}

	patch_docs_indexes!(index_paths)?
	replace_each_in_file_prefix!(
		"${docs_dir}/index.html",
		20_000,
		[
			("<title>Builtin Docs</title>", "<title>Roc Docs</title>"),
			("<title>Documentation Docs</title>", "<title>Roc Docs</title>"),
			("<title> - Documentation</title>", "<title>Roc Docs</title>"),
			(">Builtin</a></h1>", ">Roc Docs</a></h1>"),
			(">Documentation</a></h1>", ">Roc Docs</a></h1>"),
		],
	)?
	# The generated table of contents derives this fragment from heading text,
	# while the heading itself has the stable `underscore` id.
	replace_all_in_file!(
		"${docs_dir}/langref/index.html",
		"pattern-matching/#catch-all-patterns-_",
		"pattern-matching/#underscore",
	)?
	# The 0.1.0 language reference still calls itself a development version.
	langref_note = "This reference describes Roc&#39;s current development version. Features and behavior may change before 0.1.0."
	if release != "main" {
		replace_all_in_file!("${docs_dir}/langref/index.html", langref_note, "This reference describes Roc ${release}.")?
	} else {}
	replace_all_in_file!(
		"${docs_dir}/langref/index.html",
		"Features and behavior may change before 0.1.0.",
		"Features and behavior may change before the next numbered release.",
	)?

	css_patch = path("tools/docs-runtime-highlights/website-patches.css").read_utf8!()?
	replace_block_or_append_to_file!(
		"${docs_dir}/styles.css",
		"/* Roc website docs patches */",
		"/* End Roc website docs patches */",
		css_patch,
	)?

	run!("go", ["-C", "tools/docs-runtime-highlights", "run", ".", "../../${docs_dir}", "../../build/community.html"])?
	Ok({})
}

patch_docs_indexes! : List(Str) => Try({}, _)
patch_docs_indexes! = |paths|
	match paths {
		[] => Ok({})
		[first, .. as rest] => {
			patch_builtins_nav_in_file!(first)?
			replace_all_in_file!(first, "https://github.com/roc-lang/roc/blob/main/docs/mini-tutorial-new-compiler.md", "/tutorial/")?
			add_module_name_to_type_definition!(first)?
			replace_all_in_file!(
				first,
				"pattern-matching/#catch-all-patterns-_",
				"pattern-matching/#underscore",
			)?
			patch_docs_indexes!(rest)
		}
	}

patch_builtins_nav_in_file! : Str => Try({}, _)
patch_builtins_nav_in_file! = |file_path| {
	content = path(file_path).read_utf8!()?
	if content.contains("builtins-tip") {
		Ok({})
	} else {
		match content.split_first("</nav>") {
			Ok({ before, after }) => {
				tip = "<div class=\"builtins-tip\"><b>Tip:</b> <a href=\"/different-names\">Some names</a> differ from other languages.</div>"
				path(file_path).write_utf8!("${before}${tip}</nav>${after}")
			}
			Err(_) => Ok({})
		}
	}
}

add_module_name_to_type_definition! : Str => Try({}, _)
add_module_name_to_type_definition! = |file_path| {
	module_name_start = \\<h1 class="module-name">"""
	module_name_end = "</h1>"
	type_definition_start = "<code class=\"entry-type-def"
	content = path(file_path).read_utf8!()?

	match content.split_first(module_name_start) {
		Ok({ before: before_heading, after: after_heading_start }) =>
			match after_heading_start.split_first(module_name_end) {
				Ok({ before: module_name, after: after_heading }) =>
					match after_heading.split_first(type_definition_start) {
						Ok({ before: before_type_definition, after: after_type_definition_start }) => {
							if before_type_definition.contains("<article") {
								Ok({})
							} else {
								match after_type_definition_start.split_first(">") {
									Ok({ before: opening_tag_rest, after: declaration }) => {
										prefix = "${module_name} "
										if declaration.starts_with(prefix) {
											Ok({})
										} else {
											updated = "${before_heading}${module_name_start}${module_name}${module_name_end}${before_type_definition}${type_definition_start}${opening_tag_rest}>${prefix}${declaration}"
											path(file_path).write_utf8!(updated)
										}
									}
									Err(_) => Ok({})
								}
							}
						}
						Err(_) => Ok({})
					}
				Err(_) => Ok({})
			}
		Err(_) => Ok({})
	}
}

add_github_links_to_examples! : () => Try({}, _)
add_github_links_to_examples! = || {
	if !path("build/examples").is_dir!()? {
		Ok({})
	} else {
		readme_paths = list_matching_files!("build/examples", "/README.html")?
		if readme_paths.is_empty() {
			Err(NoGeneratedExampleReadmes)?
		} else {}

		examples_sha = path("content/examples/.source-revision").read_utf8!()?.trim()
		patch_example_readmes!(readme_paths, examples_sha)
	}
}

patch_example_readmes! : List(Str), Str => Try({}, _)
patch_example_readmes! = |paths, examples_sha|
	match paths {
		[] => Ok({})
		[first, .. as rest] => {
			segments = first.split_on("/").take_last(2)
			example_name =
				match segments {
					[name, _] => name
					_ => ""
				}
			github_logo = "<svg viewBox=\"0 0 98 96\" height=\"25\" xmlns=\"http://www.w3.org/2000/svg\" fill-rule=\"evenodd\" clip-rule=\"evenodd\" role=\"img\" id=\"gh-logo\"><path d='M48.854 0C21.839 0 0 22 0 49.217c0 21.756 13.993 40.172 33.405 46.69 2.427.49 3.316-1.059 3.316-2.362 0-1.141-.80-5.052-.80-9.127-13.59 2.934-16.42-5.867-16.42-5.867-2.184-5.704-5.42-7.17-5.42-7.17-4.448-3.015.324-3.015.324-3.015 4.934.326 7.523 5.052 7.523 5.052 4.367 7.496 11.404 5.378 14.235 4.074.404-3.178 1.699-5.378 3.074-6.6-10.839-1.141-22.243-5.378-22.243-24.283 0-5.378 1.94-9.778 5.014-13.2-.485-1.222-2.184-6.275.486-13.038 0 0 4.125-1.304 13.426 5.052a46.97 46.97 0 0 1 12.214-1.63c4.125 0 8.33.571 12.213 1.63 9.302-6.356 13.427-5.052 13.427-5.052 2.67 6.763.97 11.816.485 13.038 3.155 3.422 5.015 7.822 5.015 13.2 0 18.905-11.404 23.06-22.324 24.283 1.78 1.548 3.316 4.481 3.316 9.126 0 6.6-.80 11.897-.80 13.526 0 1.304.89 2.853 3.316 2.364 19.412-6.52 33.405-24.935 33.405-46.691C97.707 22 75.788 0 48.854 0z'></path></svg>"
			link = "https://github.com/roc-lang/examples/tree/${examples_sha}/examples/${example_name}"
			insert = "<a id=\"gh-example-link\" href=\"${link}\" aria-label=\"view on github\">${github_logo}</a>"
			insert_after_first_if_missing!(first, "id=\"gh-example-link\"", "</h1>", insert)?
			patch_example_readmes!(rest, examples_sha)
		}
	}

replace_all_in_file! : Str, Str, Str => Try({}, _)
replace_all_in_file! = |file_path, search, replacement| {
	content = path(file_path).read_utf8!()?
	updated = content.replace_each(search, replacement)
	if updated == content {
		Ok({})
	} else {
		path(file_path).write_utf8!(updated)
	}
}

replace_block_or_append_to_file! : Str, Str, Str, Str => Try({}, _)
replace_block_or_append_to_file! = |file_path, start_marker, end_marker, replacement| {
	content = path(file_path).read_utf8!()?
	match content.split_first(start_marker) {
		Ok({ before, after }) =>
			match after.split_first(end_marker) {
				Ok({ before: _, after: after_end }) => path(file_path).write_utf8!("${before}${replacement}${after_end}")
				Err(_) => path(file_path).write_utf8!("${before}${replacement}")
			}
		Err(_) => path(file_path).write_utf8!("${content}${replacement}")
	}
}

replace_each_in_file_prefix! : Str, U64, List((Str, Str)) => Try({}, _)
replace_each_in_file_prefix! = |file_path, prefix_len, replacements| {
	bytes = path(file_path).read_bytes!()?
	prefix_bytes = bytes.take_first(prefix_len)
	rest_bytes = bytes.drop_first(prefix_len)
	prefix = Str.from_utf8(prefix_bytes)?
	updated = replacements.fold(prefix, |content, (search, replacement)| content.replace_each(search, replacement))

	if updated == prefix {
		Ok({})
	} else {
		path(file_path).write_bytes!(Str.to_utf8(updated).concat(rest_bytes))
	}
}

insert_after_first_if_missing! : Str, Str, Str, Str => Try({}, _)
insert_after_first_if_missing! = |file_path, marker, search, insertion| {
	content = path(file_path).read_utf8!()?
	if content.contains(marker) {
		Ok({})
	} else {
		match content.split_first(search) {
			Ok({ before, after }) => path(file_path).write_utf8!("${before}${search}${insertion}${after}")
			Err(_) => Ok({})
		}
	}
}

list_matching_files! : Str, Str => Try(List(Str), _)
list_matching_files! = |root, suffix| {
	files = list_files_recursive!(path(root))?
	Ok(files.map(Path.display).keep_if(|file_path| file_path.ends_with(suffix)))
}

list_files_recursive! : Path.Path => Try(List(Path.Path), _)
list_files_recursive! = |root|
	match root.type!() {
		Ok(IsFile) => Ok([root])
		Ok(IsDir) => list_child_files_recursive!(root.list!()?, [])
		Ok(_) => Ok([])
		Err(err) => Err(err)
	}

list_child_files_recursive! : List(Path.Path), List(Path.Path) => Try(List(Path.Path), _)
list_child_files_recursive! = |children, accumulated|
	match children {
		[] => Ok(accumulated)
		[first, .. as rest] => {
			nested = list_files_recursive!(first)?
			list_child_files_recursive!(rest, accumulated.concat(nested))
		}
	}

read_cache_millis! : Str => Try(I128, _)
read_cache_millis! = |file_path|
	I128.from_str(path(file_path).read_utf8!()?)

write_cache_millis! : Str => Try({}, _)
write_cache_millis! = |file_path|
	path(file_path).write_utf8!(Utc.to_millis_since_epoch(Utc.now!()).to_str())

max_mtime_in_dirs_millis! : List(Str) => Try(I128, _)
max_mtime_in_dirs_millis! = |roots|
	max_mtime_in_roots!(roots, 0)

max_mtime_in_roots! : List(Str), I128 => Try(I128, _)
max_mtime_in_roots! = |roots, maximum|
	match roots {
		[] => Ok(maximum)
		[first, .. as rest] =>
			match max_mtime_in_path_millis!(path(first)) {
				Ok(value) => max_mtime_in_roots!(rest, I128.max(maximum, value))
				Err(_) => max_mtime_in_roots!(rest, maximum)
			}
	}

max_mtime_in_path_millis! : Path.Path => Try(I128, _)
max_mtime_in_path_millis! = |root| {
	files = list_files_recursive!(root)?
	max_mtime_in_files!(files, 0)
}

max_mtime_in_files! : List(Path.Path), I128 => Try(I128, _)
max_mtime_in_files! = |files, maximum|
	match files {
		[] => Ok(maximum)
		[first, .. as rest] => {
			modified_millis = Utc.to_millis_since_epoch(first.time_modified!()?)
			max_mtime_in_files!(rest, I128.max(maximum, modified_millis))
		}
	}

path : Str -> Path.Path
path = |str| Path.utf8(str)

run! : Str, List(Str) => Try({}, _)
run! = |program, args|
	Cmd.call!(OsStr.from_str(program), args.map(OsStr.from_str))
