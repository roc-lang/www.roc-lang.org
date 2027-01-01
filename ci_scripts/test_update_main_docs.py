import io
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest.mock import patch

import update_main_docs as updater


def release(tag, published_at, platforms=updater.REQUIRED_PLATFORMS, draft=False):
    suffix = tag.removeprefix("nightly-")
    return {"tag_name": tag, "published_at": published_at, "draft": draft,
            "assets": [{"name": f"roc_nightly-{p}-{suffix}.tar.gz"} for p in platforms]}


class MainDocsUpdateTests(unittest.TestCase):
    def test_newest_complete_nightly_is_chosen(self):
        releases = [
            release("nightly-2026-12-31-ccccccc-safe", "2026-12-31T19:00:00Z"),
            release("nightly-2026-12-31-ddddddd", "2026-12-31T18:00:00Z", ["linux_x86_64"]),
            release("nightly-2026-12-31-eeeeeee", "2026-12-31T18:00:00Z", draft=True),
            release("nightly-2026-12-30-aaaaaaa", "2026-12-30T17:00:00Z"),
            release("nightly-2026-12-30-bbbbbbb", "2026-12-30T18:00:00Z"),
        ]
        self.assertEqual(updater.newest_nightly(releases), "nightly-2026-12-30-bbbbbbb")

    def test_no_usable_nightly_is_an_error(self):
        with self.assertRaises(SystemExit):
            updater.newest_nightly([])

    def test_only_the_pin_line_changes_and_only_once(self):
        releases = [release("nightly-2026-12-30-bbbbbbb", "2026-12-30T18:00:00Z")]
        with tempfile.TemporaryDirectory() as directory:
            pin = Path(directory) / "main-docs-version.txt"
            pin.write_text("# Comment\nnightly-2026-12-01-aaaaaaa\n")
            outputs = []
            with patch.object(updater, "VERSION_PATH", str(pin)), \
                 patch.object(updater, "fetch_json", return_value=releases):
                for _ in range(2):
                    with redirect_stdout(io.StringIO()) as output:
                        updater.main()
                    outputs.append(output.getvalue())
            self.assertEqual(pin.read_text(), "# Comment\nnightly-2026-12-30-bbbbbbb\n")
            self.assertEqual(outputs, ["nightly-2026-12-30-bbbbbbb\n", ""])


if __name__ == "__main__":
    unittest.main()
