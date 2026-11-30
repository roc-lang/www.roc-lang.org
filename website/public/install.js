const form = document.getElementById("install-options");
const { version, os, arch, method } = form.elements;
const installerRelease = form.querySelector("[name=version][checked]").value;
const rocRepo = "https://github.com/roc-lang/roc";
const nightliesRepo = "https://github.com/roc-lang/nightlies";

const picker = document.getElementById("other-releases");
const recentReleases = new Map();
let selectedTag = installerRelease;
let brewRelease;

async function loadBrewRelease() {
  try {
    const response = await fetch("https://raw.githubusercontent.com/roc-lang/homebrew-roc/main/Formula/roc.rb");
    if (!response.ok) return;
    const formula = await response.text();
    // The tap pins the Roc release in its binary download URLs.
    const pin = formula.match(/^\s*url "https:\/\/github\.com\/roc-lang\/roc\/releases\/download\/([^/"]+)\//m);
    if (pin) {
      brewRelease = pin[1];
      document.getElementById("brew-version-hint").hidden = true;
      render();
    }
  } catch {
    // The instructions include a local brew info command when the tap is unreachable.
  }
}

async function loadReleaseOptions() {
  let releases;
  try {
    const response = await fetch("https://api.github.com/repos/roc-lang/roc/releases?per_page=20");
    if (!response.ok) return;
    releases = await response.json();
  } catch {
    return; // More... still opens the full release list.
  }
  const buttonTags = new Set(Array.from(version, radio => radio.value));
  releases.sort((a, b) => b.published_at.localeCompare(a.published_at));
  for (const release of releases) {
    const tag = release.tag_name;
    if (!/^v?\d+\.\d+\.\d+/.test(tag) || /^v?0\.0\.0-/.test(tag)) continue;
    recentReleases.set(tag, release);
    if (!buttonTags.has(tag)) picker.add(new Option(tag, tag), picker.lastElementChild);
  }
  render();
}

function archivePrefix() {
  const cpu = os.value === "macos" && arch.value === "arm64" ? "apple_silicon" : arch.value;
  const build = selectedTag === "nightly" ? "roc_nightly-" : "roc-";
  return build + os.value + "_" + (cpu ? cpu + "-" : "");
}

function unavailable(choice) {
  if (choice === "script" && selectedTag !== installerRelease) {
    return version.value === "nightly" ? "Nightly builds have no install script." : "There is no install script for " + selectedTag + ".";
  }
  const packages = choice === "brew" || choice === "nix";
  if (packages && (os.value === "windows" || os.value === "other")) {
    return "Homebrew and Nix are only available on macOS and Linux.";
  }
  if (os.value === "other" && choice !== "source") {
    return "Other systems require a source build.";
  }
  const release = recentReleases.get(selectedTag);
  if (choice === "archive" && release) {
    return release.assets.some(file => file.name.startsWith(archivePrefix())) ? "" : "This release has no archive for the selected platform.";
  }
  if (choice === "script" && os.value === "windows" && arch.value === "arm64") {
    return "The Windows install script supports x86_64.";
  }
  if (choice === "brew" && selectedTag !== (brewRelease || installerRelease)) {
    return brewRelease ? "Homebrew installs " + brewRelease + "." : "Run brew info roc-lang/roc/roc to check the version in the tap.";
  }
  if (choice === "nix") {
    if (os.value === "macos" && arch.value === "x86_64") return "The macOS Nix package requires Apple Silicon.";
    if (version.value !== "nightly") return "Choose Nightly for the nixpkgs-unstable package.";
  }
  return "";
}

// The release page stays usable if GitHub's API is offline or rate-limited.
const requestedReleases = new Set();
async function loadRelease(tag) {
  if (recentReleases.has(tag) || requestedReleases.has(tag)) return;
  requestedReleases.add(tag);
  const endpoint = "https://api.github.com/repos/roc-lang/" +
    (tag === "nightly" ? "nightlies/releases/latest" : "roc/releases/tags/" + encodeURIComponent(tag));
  try {
    const response = await fetch(endpoint);
    if (!response.ok) return;
    recentReleases.set(tag, await response.json());
    if (selectedTag === tag) render();
  } catch {
    // Keep the link to the release page available.
  }
}

function updateArchive() {
  const tag = selectedTag;
  const latest = tag === "nightly";
  const repo = latest ? nightliesRepo : rocRepo;
  const system = os.value;
  const processor = arch.value;
  const prefix = archivePrefix();
  const link = document.getElementById("archive-link");
  const hint = document.getElementById("archive-hint");
  const digest = document.getElementById("archive-digest");
  const checksumHint = document.getElementById("checksum-hint");
  digest.hidden = true;
  checksumHint.hidden = false;
  link.href = latest ? repo + "/releases/latest" : repo + "/releases/tag/" + encodeURIComponent(tag);
  link.textContent = latest ? "Browse nightly archives" : "Browse " + tag + " archives";
  hint.textContent = processor ? " — look for a file starting with " + prefix : " — select your processor for a direct download.";
  if (!processor) return;

  const asset = recentReleases.get(tag)?.assets.find(file => file.name.startsWith(prefix));
  if (!asset) return;
  link.href = asset.browser_download_url;
  link.textContent = "Download " + asset.name;
  hint.textContent = "";
  if (asset.digest?.startsWith("sha256:")) {
    const command = { linux: "sha256sum", macos: "shasum -a 256", windows: "Get-FileHash -Algorithm SHA256 -LiteralPath" }[system];
    const filename = asset.name.replaceAll("'", system === "windows" ? "''" : "'\\''");
    digest.querySelector("samp").textContent = `${command} '${filename}'`;
    digest.querySelector("code").textContent = asset.digest.slice(7);
    digest.hidden = false;
    checksumHint.hidden = true;
  }
}

const note = document.getElementById("availability");
let explainedLabel;
function explain(label) {
  explainedLabel = label;
  note.textContent = label?.dataset.reason || "";
}

for (const radio of method) {
  const label = radio.parentElement;
  label.onpointerenter = event => {
    if (radio.disabled && event.pointerType === "mouse") explain(label);
  };
  label.onpointerleave = event => {
    if (event.pointerType === "mouse" && explainedLabel === label) explain();
  };
  label.onfocus = () => {
    if (radio.disabled && label.matches(":focus-visible")) explain(label);
  };
  label.onblur = () => {
    if (explainedLabel === label) explain();
  };
  label.onclick = event => {
    if (!radio.disabled) return;
    event.preventDefault();
    if (event.pointerType !== "mouse") explain(explainedLabel === label ? null : label);
  };
}

let preferredMethod = "script";
function render() {
  document.getElementById("processor").hidden = os.value === "other";
  for (const block of document.querySelectorAll("[data-os]")) block.hidden = block.dataset.os !== os.value;
  explain();
  for (const radio of method) {
    const reason = unavailable(radio.value);
    radio.disabled = Boolean(reason);
    const label = radio.parentElement;
    label.dataset.reason = reason;
    if (reason) label.tabIndex = 0;
    else label.removeAttribute("tabindex");
  }
  method.value = unavailable(preferredMethod) ? Array.from(method).find(radio => !radio.disabled).value : preferredMethod;
  for (const panel of document.querySelectorAll("[data-method]")) panel.hidden = panel.dataset.method !== method.value;
  for (const block of document.querySelectorAll("[data-shell]")) {
    block.hidden = block.dataset.shell !== (os.value === "windows" ? "windows" : "unix");
  }
  const revision = selectedTag === "nightly" ? "main" : selectedTag;
  document.getElementById("source-link").href = rocRepo + "/blob/" + encodeURIComponent(revision) + "/BUILDING_FROM_SOURCE.md";
  if (method.value === "archive" || (os.value === "windows" && arch.value === "arm64")) loadRelease(selectedTag);
  if (method.value === "archive") updateArchive();
}

const platform = navigator.userAgentData?.platform || navigator.platform;
const linkedOS = location.hash.slice(1);
if (Array.from(os).some(radio => radio.value === linkedOS)) os.value = linkedOS;
else if (/Win/i.test(platform)) os.value = "windows";
else if (/Mac/i.test(platform) && navigator.maxTouchPoints < 2) os.value = "macos";
else if (/Linux/i.test(platform) && !/Android/i.test(navigator.userAgent)) os.value = "linux";

form.addEventListener("change", event => {
  if (event.target === picker) {
    if (picker.value === "more") {
      picker.value = version.value ? "" : selectedTag;
      location.assign(rocRepo + "/releases");
      return;
    }
    selectedTag = picker.value;
    for (const radio of version) radio.checked = false;
  } else if (event.target.name === "version") {
    picker.value = "";
    selectedTag = version.value;
  }
  if (event.target.name === "method") preferredMethod = method.value;
  render();
});
render();
form.hidden = false;
loadReleaseOptions();
loadBrewRelease();

// Some browsers report the CPU directly. Leave the choice open when they don't.
if (!linkedOS && os.value !== "other" && navigator.userAgentData?.getHighEntropyValues) {
  const detectedOS = os.value;
  navigator.userAgentData.getHighEntropyValues(["architecture", "bitness"]).then(info => {
    if (os.value !== detectedOS || arch.value || info.bitness !== "64") return;
    if (info.architecture === "arm") arch.value = "arm64";
    if (info.architecture === "x86") arch.value = "x86_64";
    render();
  }).catch(() => {});
}
