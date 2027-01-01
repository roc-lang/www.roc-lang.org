## A published Roc nightly, such as `nightly-2026-12-31-c54e76d`.
Nightly :: { date : Str, commit : Str }.{

	## Rejects variants such as `nightly-2026-12-31-c54e76d-safe`.
	from_tag : Str -> Try(Nightly, [NotANightly(Str)])
	from_tag = |tag|
		match tag.split_on("-") {
			["nightly", year, month, day, hash] if has_digits(year, 4) and has_digits(month, 2) and has_digits(day, 2) and is_commit(hash) =>
				Ok({ date: "${year}-${month}-${day}", commit: hash })

			_ => Err(NotANightly(tag))
		}

	to_tag : Nightly -> Str
	to_tag = |nightly| "nightly-${nightly.date}-${nightly.commit}"

	## The abbreviated roc-lang/roc commit that the nightly was built from.
	commit : Nightly -> Str
	commit = |nightly| nightly.commit

	## The name of the release asset for a target such as `linux_x86_64`.
	archive_name : Nightly, Str -> Str
	archive_name = |nightly, target| "roc_nightly-${target}-${nightly.date}-${nightly.commit}.tar.gz"

	## Reads the contents of a version file: one nightly, blank lines, and `#` comments.
	from_version_file : Str -> Try(Nightly, [NotANightly(Str), ExpectedOneNightly(List(Str))])
	from_version_file = |contents|
		match contents.split_on("\n").map(Str.trim).drop_if(is_blank_or_comment) {
			[tag] => Nightly.from_tag(tag)
			tags => Err(ExpectedOneNightly(tags))
		}

	## Puts the nightly in the contents of a version file, keeping its comments.
	pin_in_version_file : Nightly, Str -> Str
	pin_in_version_file = |nightly, contents|
		contents
			.split_on("\n")
			.map(|line| if (is_blank_or_comment(line.trim())) line else nightly.to_tag())
			|> Str.join_with("\n")

	is_eq : _
}

has_digits : Str, U64 -> Bool
has_digits = |text, count| {
	bytes = text.to_utf8()
	bytes.len() == count and bytes.all(|byte| byte >= '0' and byte <= '9')
}

is_commit : Str -> Bool
is_commit = |text|
	!text.is_empty()
		and text.to_utf8().all(|byte| (byte >= '0' and byte <= '9') or (byte >= 'a' and byte <= 'f'))

is_blank_or_comment : Str -> Bool
is_blank_or_comment = |line| line.is_empty() or line.starts_with("#")

## A nightly's tag gives its commit and asset names.
expect {
	nightly = Nightly.from_tag("nightly-2026-12-31-c54e76d")?

	actual =
		\\tag: ${nightly.to_tag()}
		\\commit: ${nightly.commit()}
		\\archive: ${nightly.archive_name("linux_x86_64")}

	expected =
		\\tag: nightly-2026-12-31-c54e76d
		\\commit: c54e76d
		\\archive: roc_nightly-linux_x86_64-2026-12-31-c54e76d.tar.gz

	actual == expected
}

## Variants, releases, and malformed tags are not nightlies.
expect {
	tags = [
		"nightly-2026-12-31-c54e76d-safe",
		"nightly-2026-12-31-",
		"nightly-2026-12-31-C54E76D",
		"nightly-2026-12-31-main",
		"nightly-2026-12-3-c54e76d",
		"nightly-2026-12-3x-c54e76d",
		"0.1.0",
		"",
	]
	tags.keep_oks(Nightly.from_tag).is_empty()
}

## Comments and blank lines in a version file are ignored.
expect {
	nightly = Nightly.from_version_file("# Comment\n\n nightly-2026-12-01-aaaaaaa\n")?
	nightly.to_tag() == "nightly-2026-12-01-aaaaaaa"
}

## A version file without a nightly is refused.
expect Nightly.from_version_file("# Comment\n") == Err(ExpectedOneNightly([]))

## A version file with several nightlies is refused.
expect {
	tags = ["nightly-2026-12-01-aaaaaaa", "nightly-2026-12-02-bbbbbbb"]
	Nightly.from_version_file(Str.join_with(tags, "\n")) == Err(ExpectedOneNightly(tags))
}

## Pinning a nightly changes only the line with the old one.
expect {
	nightly = Nightly.from_tag("nightly-2026-12-30-bbbbbbb")?
	nightly.pin_in_version_file("# Comment\nnightly-2026-12-01-aaaaaaa\n") == "# Comment\nnightly-2026-12-30-bbbbbbb\n"
}
