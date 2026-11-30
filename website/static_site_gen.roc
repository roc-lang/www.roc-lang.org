app [main!] { pf: platform "https://github.com/lukewilliamboswell/basic-ssg/releases/download/0.16.1/4VEduWR78R5y4SVypbTF1xBX52J8JxWTw1ufoPpzVcYg.tar.zst" }

import "./public/install_roc.sh" as installer_script : Str

import pf.SSG
import pf.Path
import pf.OsStr
import pf.Html
import pf.HtmlAttributes exposing [aria_hidden, aria_label, charset, class, color, content, href, id, lang, name, rel, src, title]

main! : List(OsStr) => Try({}, [Exit(I32), PagesError(Str), ParseError(Str), WriteError(Str)])
main! = |args|
	match args.drop_first(1) {
		[input_dir_arg, output_dir_arg] => {
			input_dir = Path.from_os_str(input_dir_arg)
			output_dir = Path.from_os_str(output_dir_arg)
			pages = SSG.markdown_pages!(input_dir)?

			process_all!(pages, input_dir, output_dir)
		}

		_ => Err(Exit(1))
	}

process_all! : List(SSG.Page), Path.Path, Path.Path => Try({}, [ParseError(Str), WriteError(Str)])
process_all! = |pages, input_dir, output_dir|
	match pages {
		[] => Ok({})
		[page, .. as rest] => {
			process_page!(page, input_dir, output_dir)?
			process_all!(rest, input_dir, output_dir)
		}
	}

process_page! : SSG.Page, Path.Path, Path.Path => Try({}, [ParseError(Str), WriteError(Str)])
process_page! = |page, input_dir, output_dir| {
	in_html = SSG.parse_markdown!(page.source_path)?
	content =
		if page.url == "/install/index.html" {
			guides = install_guides!(["macos", "linux", "windows", "other"], input_dir)?
			in_html.replace_each("INSTALLER_RELEASE", installer_release)
				.replace_each("<!-- INSTALL_NO_JS -->", "<noscript>${guides}</noscript>")
		} else {
			in_html
		}
	out_html = transform(page.url, content)

	SSG.write_file!({ output_dir, output_path: page.output_path, content: out_html })
}

# Keep the existing OS guides as the no-JavaScript version of the install page.
install_guides! : List(Str), Path.Path => Try(Str, [ParseError(Str)])
install_guides! = |systems, input_dir|
	match systems {
		[] => Ok("")
		[os, .. as rest] => {
			html = SSG.parse_markdown!(Path.join(input_dir, "install/${os}.md"))?
			# The combined page already has shared next steps below these guides.
			guide = html.split_first("<h2>Next Steps</h2>").map_ok(|part| part.before) ?? html
			content = guide
				.replace_each("<h2", "<h3").replace_each("</h2>", "</h3>")
				.replace_each("<h1", "<h2").replace_each("</h1>", "</h2>")
			tail = install_guides!(rest, input_dir)?
			Ok("<section id=\"${os}\">${content}</section>${tail}")
		}
	}

installer_release : Str
installer_release =
	match installer_script.split_on("\nVERSION=\"") {
		[_, rest] => rest.split_first("\"").map_ok(|part| part.before) ?? crash "Expected a quoted installer VERSION"
		_ => crash "Expected VERSION in install_roc.sh"
	}

PageInfo : {
	title : Str,
	description : Str,
}

page_data : Dict(Str, PageInfo)
page_data = Dict.empty()
	.insert("/tutorial/index.html", { title: "Tutorial | Roc", description: "Learn Roc with the introductory tutorial: functions, collections, pattern matching, types, and platforms." })
	.insert("/bdfn.html", { title: "Governance | Roc", description: "Learn about the governance model of the Roc programming language." })
	.insert("/community.html", { title: "Community | Roc", description: "Connect with the community of the Roc programming language." })
	.insert("/donate.html", { title: "Donate | Roc", description: "Support the Roc programming language by donating or sponsoring." })
	.insert("/editors.html", { title: "Editors | Roc", description: "Set up your editor for the Roc programming language." })
	.insert("/faq.html", { title: "FAQ | Roc", description: "Frequently asked questions about the Roc programming language." })
	.insert("/fast.html", { title: "Fast | Roc", description: "What does it mean that the Roc programming language is fast?" })
	.insert("/friendly.html", { title: "Friendly | Roc", description: "What does it mean that the Roc programming language is friendly?" })
	.insert("/functional.html", { title: "Functional | Roc", description: "What does it mean that the Roc programming language is functional?" })
	.insert("/index.html", { title: "The Roc Programming Language", description: "A fast, friendly, functional language." })
	.insert("/foundation.html", { title: "Foundation | Roc", description: "Learn about the Roc Programming Language Foundation." })
	.insert("/different-names.html", { title: "Different Names | Roc", description: "Names of things in Roc that differ from other languages." })
	.insert("/repl/index.html", { title: "REPL | Roc", description: "Try the Roc programming language in an online REPL." })
	.insert("/examples/index.html", { title: "Examples | Roc", description: "Explore Roc examples by topic, from language basics and error handling to packages, platforms, and complete programs." })
	.insert("/install/index.html", { title: "Install | Roc", description: "How to install the Roc programming language." })
	.insert("/install/other.html", { title: "Install Roc on other systems | Roc", description: "Roc installation guide for other systems" })
	.insert("/install/linux.html", { title: "Install Roc on Linux | Roc", description: "Roc installation guide for Linux" })
	.insert("/install/macos.html", { title: "Install Roc on macOS | Roc", description: "Roc installation guide for macOS" })
	.insert("/install/windows.html", { title: "Install Roc on Windows | Roc", description: "Roc installation guide for Windows" })
	.insert("/install/getting_started.html", { title: "Getting started | Roc", description: "How to get started with Roc" })
	.insert("/installnew/index.html", { title: "Install | Roc", description: "How to install the Roc programming language." })
	.insert("/installnew/other.html", { title: "Install on other systems | Roc", description: "Roc installation guide for other systems" })
	.insert("/installnew/unix.html", { title: "Install on Unix | Roc", description: "Roc installation guide for Unix" })
	.insert("/installnew/windows.html", { title: "Install on Windows | Roc", description: "Roc installation guide for Windows" })
	.insert("/installnew/nix.html", { title: "Usage on Nix | Roc", description: "Roc usage guide for Nix" })
	.insert("/license/index.html", { title: "License | Roc", description: "The software license for the code in the Roc programming language." })
	.insert("/404.html", { title: "Page Not Found | Roc", description: "The page you requested could not be found." })

get_page_info : Str -> PageInfo
get_page_info = |page_path_str|
	match page_data.get(page_path_str) {
		Ok(page_info) => page_info
		Err(_) =>
			if page_path_str.contains("/examples/") {
				match page_path_str.split_on("/").take_last(2) {
					[page_title, _] => {
						title: "${page_title} | Roc",
						description: "${page_title} example in the Roc programming language.",
					}
					_ => {
						crash "Expected an example page path with a parent directory, got ${page_path_str}."
					}
				}
			} else {
				crash "Web page ${page_path_str} did not have a title and description specified in page_data. Please add one to website/static_site_gen.roc."
			}
	}

# The address a page is served at: without "index.html" or ".html".
page_url : Str -> Str
page_url = |page_path_str| {
	path =
		if page_path_str.ends_with("/index.html") {
			page_path_str.drop_suffix("index.html")
		} else {
			page_path_str.drop_suffix(".html")
		}

	"https://www.roc-lang.org${path}"
}

# For link previews on social media and in chat apps.
social_meta : Str, Str -> Html.Node
social_meta = |property, value|
	Html.meta([Html.attribute("property")(property), content(value)])

transform : Str, Str -> Str
transform = |page_path_str, html_content|
	Html.render_document(view(page_path_str, html_content))

view : Str, Str -> Html.Node
view = |page_path_str, html_content|
	Html.html(
		[lang("en"), class("no-js")],
		[
			view_head(page_path_str),
			view_body(page_path_str, html_content),
		],
	)

view_head : Str -> Html.Node
view_head = |page_path_str| {
	page_info = get_page_info(page_path_str)

	Html.head(
		[],
		[
			Html.meta([charset("utf-8")]),
			Html.title([], [Html.text(page_info.title)]),
			Html.meta([name("description"), content(page_info.description)]),
			Html.meta([name("viewport"), content("width=device-width, initial-scale=1")]),
			social_meta("og:type", "website"),
			social_meta("og:site_name", "Roc"),
			social_meta("og:title", page_info.title),
			social_meta("og:description", page_info.description),
			social_meta("og:url", page_url(page_path_str)),
			social_meta("og:image", "https://www.roc-lang.org/social-card.png"),
			social_meta("og:image:width", "1200"),
			social_meta("og:image:height", "630"),
			social_meta("og:image:alt", "The Roc logo, a purple origami bird, next to the name Roc and the tagline: a fast, friendly, functional language."),
			Html.meta([name("twitter:card"), content("summary_large_image")]),
			Html.link([rel("icon"), href("/favicon.svg")]),
			Html.link([rel("stylesheet"), href("/site.css")]),
			Html.link([rel("stylesheet"), href("/site-header.css")]),
			# Safari ignores rel="icon" and only respects rel="mask-icon". It renders the
			# SVG with fill="#000" unless this hardcoded color attribute overrides it.
			Html.link([rel("mask-icon"), href("/favicon.svg"), color("#7d59dd")]),
			# Remove no-js before the body renders to avoid a flash of hidden content.
			Html.script([], [Html.text("document.documentElement.className = document.documentElement.className.replace('no-js', '');")]),
			Html.script([src("/compiler.js")], []),
			Html.script([src("/background.js"), Html.attribute("defer")("")], []),
		],
	)
}

view_body : Str, Str -> Html.Node
view_body = |page_path_str, html_content| {
	body_attrs =
		match page_path_str {
			"/index.html" => [id("homepage-main")]
			"/tutorial.html" => [id("tutorial-main"), class("article-layout")]
			"/examples/index.html" => [id("examples-main"), class("article-layout")]
			_ =>
				if page_path_str.starts_with("/examples/") and page_path_str != "/examples/index.html" {
					[id("example-main")]
				} else {
					[class("article-layout")]
				}
		}

	Html.body(
		body_attrs,
		[
			Html.a([class("skip-link"), href("#main-content")], [Html.text("Skip to content")]),
			view_navbar(page_path_str),
			# The repository's Markdown is trusted. Its rendered HTML must remain markup.
			Html.main([id("main-content")], [Html.raw(html_content)]),
			view_footer,
		],
	)
}

view_footer : Html.Node
view_footer = Html.footer(
	[],
	[
		Html.div(
			[id("footer")],
			[
				Html.nav(
					[id("footer-links"), aria_label("footer")],
					[
						Html.a([href("https://github.com/roc-lang/roc")], [Html.text("roc-lang/roc")]),
						Html.a([href("https://roc.zulipchat.com/")], [Html.text("Group chat")]),
						Html.a([href("/foundation")], [Html.text("Foundation")]),
						Html.a([href("/license/")], [Html.text("License")]),
					],
				),
			],
		),
	],
)

view_navbar : Str -> Html.Node
view_navbar = |page_path_str| {
	is_homepage = page_path_str == "/index.html"
	home_link_attrs = [id("nav-home-link"), href("/"), title("The Roc Programming Language Homepage")]
		.concat(
			if is_homepage {
				[aria_hidden("true")]
			} else {
				[]
			},
		)

	Html.header(
		[id("top-bar")],
		[
			Html.nav(
				[aria_label("primary")],
				[
					Html.a(home_link_attrs, [roc_logo, Html.span([class("home-link-text")], [Html.text("Roc")])]),
					Html.div(
						[id("top-bar-links")],
						[
							nav_link("/tutorial/", "Tutorial", page_path_str.starts_with("/tutorial/")),
							nav_link("/install", "Install", page_path_str.starts_with("/install/")),
							nav_link("/examples", "Examples", page_path_str.starts_with("/examples/")),
							nav_link("/community", "Community", page_path_str == "/community.html"),
							nav_link("/docs/main/", "Docs", Bool.False),
							nav_link("/donate", "Donate", page_path_str == "/donate.html"),
						],
					),
				],
			),
		],
	)
}

# Marks the link to the section the current page belongs to.
nav_link : Str, Str, Bool -> Html.Node
nav_link = |url, label, is_current| {
	current_attrs =
		if is_current {
			[Html.attribute("aria-current")("page")]
		} else {
			[]
		}

	Html.a([href(url)].concat(current_attrs), [Html.text(label)])
}

roc_logo : Html.Node
roc_logo = Html.element("svg")(
	[
		Html.attribute("viewBox")("0 -6 51 58"),
		Html.attribute("xmlns")("http://www.w3.org/2000/svg"),
		Html.attribute("aria-labelledby")("logo-link"),
		Html.attribute("role")("img"),
		class("roc-logo"),
	],
	[
		Html.element("title")([id("logo-link")], [Html.text("Return to Roc Home")]),
		Html.element("polygon")(
			[
				Html.attribute("role")("presentation"),
				Html.attribute("points")("0,0 23.8834,3.21052 37.2438,19.0101 45.9665,16.6324 50.5,22 45,22 44.0315,26.3689 26.4673,39.3424 27.4527,45.2132 17.655,53 23.6751,22.7086"),
			],
			[],
		),
	],
)

