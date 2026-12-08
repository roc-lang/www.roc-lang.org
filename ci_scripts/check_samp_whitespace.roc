app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
	roc: "0.1.0",
}

import pf.OsStr
import pf.Path
import pf.Stderr
import pf.Stdout

# Fails if any HTML file under the given directories has whitespace right after
# an opening <samp> tag. Inside <pre>, that whitespace shows up as blank lines
# at the top of the code block. See https://github.com/roc-lang/roc/issues/12670
#
# Usage: roc ci_scripts/check_samp_whitespace.roc <dir>...

main! : List(OsStr) => Try({}, _)
main! = |args| {
	if args.is_empty() {
		Stderr.line!("Usage: roc ci_scripts/check_samp_whitespace.roc <dir>...")?
		return Err(Exit(2))
	}

	var $padded_tag_count = 0
	for dir in args.map(Path.from_os_str) {
		html_files = find_files!(dir)?.keep_if(|path| path.display().ends_with(".html"))
		for file in html_files {
			count = count_padded_samp_tags(file.read_utf8!()?)
			if count > 0 {
				Stdout.line!("${file.display()}: ${count.to_str()} <samp> tag(s) followed by whitespace")?
				$padded_tag_count = $padded_tag_count + count
			}
		}
	}

	if $padded_tag_count == 0 {
		Ok({})
	} else {
		Stderr.line!("Remove the whitespace right after <samp>; it renders as blank lines at the top of code blocks.")?
		Err(Exit(1))
	}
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

## Counts opening `<samp>` tags that are directly followed by whitespace.
count_padded_samp_tags : Str -> U64
count_padded_samp_tags = |html|
	html
		.split_on("<samp")
		.drop_first(1)
		.count_if(
			|after_name|
				match after_name.split_first(">") {
					Ok({ before: attributes, after: content }) => {
						# Rules out other tags that start with "<samp", like <sample>.
						is_samp_tag = attributes.is_empty() or has_leading_whitespace(attributes)
						is_samp_tag and has_leading_whitespace(content)
					}

					Err(NotFound) => False
				},
		)

has_leading_whitespace : Str -> Bool
has_leading_whitespace = |text|
	match text.to_utf8() {
		[' ', ..] | ['\t', ..] | ['\n', ..] | ['\r', ..] => True
		_ => False
	}

## A newline after <samp> is reported.
expect count_padded_samp_tags("<pre><samp>\nmain = 1</samp></pre>") == 1

## Spaces, tabs, and carriage returns are reported too.
expect count_padded_samp_tags("<samp> a</samp><samp>\ta</samp><samp>\r\na</samp>") == 3

## Attributes are skipped, including ones spread over several lines.
expect count_padded_samp_tags("<samp class=\"x\"\n  id=\"y\">\na</samp>") == 1

## Only the tags followed by whitespace are counted.
expect count_padded_samp_tags("<samp>a</samp><samp>\nb</samp><samp>c</samp>") == 1

## Code that starts right after <samp> passes.
expect count_padded_samp_tags("<pre><samp class=\"x\">main = 1\n</samp></pre>") == 0

## Whitespace after a closing </samp> is fine.
expect count_padded_samp_tags("<samp>a</samp>\n<p>b</p>") == 0

## Tags that only start with "samp" are not <samp>.
expect count_padded_samp_tags("<sample>\na</sample>") == 0

## An unterminated tag at the end of a file is not counted.
expect count_padded_samp_tags("<p>a</p><samp") == 0
