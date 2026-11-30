"""Pin both installers to the newest stable Roc release with verified asset metadata."""

import re
import sys
from pathlib import Path

from update_roc_release import PS1_PATH, SH_PATH, fetch_json

RELEASES = "https://api.github.com/repos/roc-lang/roc/releases"
VERSION = r"[0-9]+\.[0-9]+\.[0-9]+"
UNIX_ARCHIVES = {
    "linux_arm64": "SHA_LINUX_ARM64",
    "linux_x86_64": "SHA_LINUX_X86_64",
    "macos_apple_silicon": "SHA_MACOS_ARM64",
    "macos_x86_64": "SHA_MACOS_X86_64",
}


def version_number(tag):
    return tuple(map(int, tag.removeprefix("v").split(".")))


def latest_stable():
    candidates = []
    page = 1
    while True:
        releases = fetch_json(f"{RELEASES}?per_page=100&page={page}")
        for release in releases:
            if (not release["draft"] and not release["prerelease"]
                    and re.fullmatch("v?" + VERSION, release["tag_name"])):
                candidates.append(release)
        if len(releases) < 100:
            return max(candidates, key=lambda r: version_number(r["tag_name"]), default=None)
        page += 1


def update_installers(release, shell_path, windows_path):
    tag = release["tag_name"]
    assets = {asset["name"]: asset for asset in release["assets"]}

    def checksum(filename):
        asset = assets.get(filename, {})
        digest = asset.get("digest") or ""
        if asset.get("state") != "uploaded" or not re.fullmatch(r"sha256:[0-9a-f]{64}", digest):
            raise ValueError(f"Missing uploaded archive or SHA-256 digest for {filename}")
        return digest.removeprefix("sha256:")

    shell = shell_path.read_text()
    windows = windows_path.read_text()
    pins = [re.search(r'^VERSION="([^"]+)"$', shell, re.M),
            re.search(r'^\$Version = "([^"]+)"$', windows, re.M)]
    if not all(pins):
        raise ValueError("Cannot read both installer version pins")
    for pin in pins:
        current = re.match("v?" + VERSION, pin[1])
        if current and version_number(current[0]) > version_number(tag):
            raise ValueError(f"Refusing to replace newer installer pin {pin[1]} with {tag}")
    if all(pin[1] == tag for pin in pins):
        return False

    def replace(text, name, value):
        pattern = rf'^({re.escape(name)}\s*=\s*)"[^"\n]*"$'
        text, count = re.subn(pattern, rf'\g<1>"{value}"', text, flags=re.M)
        if count != 1:
            raise ValueError(f"Expected one assignment to {name}")
        return text

    shell = replace(shell, "VERSION", tag)
    for platform, variable in UNIX_ARCHIVES.items():
        shell = replace(shell, variable, checksum(f"roc-{platform}-{tag}.tar.gz"))
    windows = replace(windows, "$Version", tag)
    windows = replace(windows, "$Sha_Windows_x86_64", checksum(f"roc-windows_x86_64-{tag}.zip"))

    # Validate every archive and replacement before changing either file.
    shell_path.write_text(shell)
    windows_path.write_text(windows)
    return True


if __name__ == "__main__":
    release = latest_stable()
    if release is None:
        print("No numbered stable release has been published.", file=sys.stderr)
    elif update_installers(release, Path(SH_PATH), Path(PS1_PATH)):
        print(release["tag_name"])
    else:
        print("Both installers already pin the latest stable release.", file=sys.stderr)
