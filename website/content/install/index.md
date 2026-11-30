# Install Roc

Choose your version, operating system, processor, and installation method below, then follow the instructions.

<div id="install-guide">
<form id="install-options" hidden>
  <fieldset>
    <legend>Version</legend>
    <div class="choices">
      <label><input type="radio" name="version" value="INSTALLER_RELEASE" checked> INSTALLER_RELEASE</label>
      <label><input type="radio" name="version" value="nightly"> Nightly</label>
      <select id="other-releases" aria-label="Other releases">
        <option value="" selected disabled>Other releases</option>
        <option value="more">More...</option>
      </select>
    </div>
  </fieldset>
  <fieldset>
    <legend>Operating system</legend>
    <div class="choices">
      <label><input type="radio" name="os" value="macos"> macOS</label>
      <label><input type="radio" name="os" value="linux"> Linux</label>
      <label><input type="radio" name="os" value="windows"> Windows</label>
      <label><input type="radio" name="os" value="other" checked> Other</label>
    </div>
  </fieldset>
  <fieldset id="processor">
    <legend>Processor</legend>
    <div class="choices">
      <label><input type="radio" name="arch" value="x86_64"> x86_64</label>
      <label><input type="radio" name="arch" value="arm64"> ARM64</label>
      <details>
        <summary aria-label="Which processor do I have?" title="Which processor do I have?">ⓘ</summary>
        <p data-os="macos">Open the Apple menu → About This Mac. An Apple chip uses ARM64. An Intel processor uses x86_64.</p>
        <p data-os="linux">Run <code>uname -m</code>. Choose ARM64 for <code>aarch64</code> or <code>arm64</code>, and x86_64 for <code>x86_64</code>.</p>
        <p data-os="windows">Open Settings → System → About. Under System type, an x64-based processor uses x86_64 and an ARM-based processor uses ARM64.</p>
      </details>
    </div>
  </fieldset>
  <fieldset>
    <legend>Installation method</legend>
    <div class="choices">
      <label><input type="radio" name="method" value="script" checked> Install script</label>
      <label><input type="radio" name="method" value="archive"> Direct archive</label>
      <label><input type="radio" name="method" value="brew"> Homebrew</label>
      <label><input type="radio" name="method" value="nix"> Nix</label>
      <label><input type="radio" name="method" value="source"> From source</label>
      <p id="availability" aria-live="polite"></p>
    </div>
  </fieldset>
</form>

<div data-method="script">

## Run the installer

<p data-shell="unix">On macOS or Linux, run this in a terminal. The installer detects your processor.</p>
<pre data-shell="unix"><samp>curl --proto '=https' --tlsv1.2 -sSf https://roc-lang.org/install_roc.sh | sh</samp></pre>
<p data-shell="windows">On x64 Windows, open PowerShell and run this command.</p>
<pre data-shell="windows"><samp>irm https://roc-lang.org/install_roc.ps1 | iex</samp></pre>

When prompted, let the installer add Roc to your PATH so you can run it from a new terminal.

</div>
<div data-method="archive">

## Download an archive

<ol>
  <li><details open>
    <summary>Download Roc for your platform</summary>
    <p><a id="archive-link" href="https://github.com/roc-lang/roc/releases">Browse Roc release archives</a><span id="archive-hint"></span></p>
    <noscript><p><a href="https://github.com/roc-lang/nightlies/releases/latest">Browse nightly archives</a></p></noscript>
  </details></li>
  <li><details>
    <summary>Check the SHA-256 checksum</summary>
    <p id="checksum-hint">Find your archive under Assets on its GitHub release page. If a SHA-256 digest is listed, compare it with the checksum of your downloaded file.</p>
    <div id="archive-digest" hidden>
      <p>Run this command in the folder where you downloaded the archive.</p>
      <pre><samp></samp></pre>
      <p>The result should match the value below. Uppercase and lowercase letters are equivalent. If the values differ, download the archive again before extracting it.</p>
      <p><code></code></p>
    </div>
  </details></li>
  <li><details>
    <summary>Extract the archive</summary>
    <p data-os="macos">In Finder, double-click the <code>.tar.gz</code> file to extract it.</p>
    <p data-os="linux">In your Linux file manager, right-click the <code>.tar.gz</code> file and choose <strong>Extract Here</strong>. In a terminal, you can also type <code>tar -xf</code> followed by a space and the archive’s filename.</p>
    <p data-shell="unix">Move the folder containing <code>roc</code> into your home directory and name it <code>roc</code>. Keep the extracted files together. The executable should now be at <code>~/roc/roc</code>.</p>
    <p data-shell="windows">In File Explorer, right-click the <code>.zip</code> file and choose <strong>Extract All</strong>. Move the folder containing <code>roc.exe</code> somewhere permanent, keeping its files together. Copy that folder’s full path from the address bar.</p>
  </details></li>
  <li><details>
    <summary>Add Roc to your PATH</summary>
    <div data-shell="unix">
      <p>For Zsh, add the line below to <code>~/.zshrc</code>. For Bash, add it to <code>~/.bashrc</code> (or <code>~/.bash_profile</code> for a login shell).</p>
      <pre><samp>export PATH="$HOME/roc:$PATH"</samp></pre>
      <p>If you use Fish, run <code>fish_add_path ~/roc</code> once instead. Open a new terminal and run <code>roc version</code>.</p>
    </div>
    <p data-shell="windows">Search the Start menu for <strong>Edit environment variables for your account</strong>. Under <strong>User variables</strong>, select <strong>Path → Edit → New</strong> and paste the folder path you copied. Confirm with <strong>OK</strong> in each window. Open a new PowerShell window and run <code>roc version</code>.</p>
  </details></li>
</ol>

</div>
<div data-method="brew">

## Install with Homebrew

With [Homebrew](https://brew.sh/) installed on Linux or macOS (Sequoia or newer), run this in a terminal.

<p id="brew-version-hint">The tap updates on its own schedule. To check the version it offers, run <code>brew info roc-lang/roc/roc</code>.</p>

```sh
brew install roc-lang/roc/roc
```

</div>
<div data-method="nix">

## Install with Nix

On Linux or Apple Silicon, [Nix](https://nixos.org/download/) can install the nightly packaged in [nixpkgs-unstable](https://github.com/NixOS/nixpkgs/blob/nixos-unstable/pkgs/by-name/ro/roc/package.nix). Its version can lag behind the latest nightly.

```sh
nix-env -f channel:nixpkgs-unstable -iA roc
```

</div>
<div data-method="source">

## Build from source

<p>Follow the <a id="source-link" href="https://github.com/roc-lang/roc/blob/main/BUILDING_FROM_SOURCE.md">source build instructions</a> for the required Zig version and build command. On other systems, platform support may vary.</p>

Add the folder containing the built Roc executable to your PATH.

</div>

## Verify the installation

Open a new terminal and check which version you installed.

```sh
roc version
```

To try Hello World, download and run this example.

<pre data-shell="unix"><samp>curl -fLO https://raw.githubusercontent.com/roc-lang/roc/refs/heads/main/test/echo/hello.roc
roc hello.roc</samp></pre>
<pre data-shell="windows"><samp>curl.exe -fLO https://raw.githubusercontent.com/roc-lang/roc/refs/heads/main/test/echo/hello.roc
roc hello.roc</samp></pre>
</div>

## Next steps

- [Set up your editor](/editors)
- [Follow the tutorial](/tutorial/)
- [Explore the examples](/examples/)
- [Frequently asked questions](/faq)
- [Practice Roc on Exercism](https://exercism.org/tracks/roc)

<script type="module" src="/install.js"></script>
