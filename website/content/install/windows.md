# Install Roc on Windows

[Install on other OS](/install?all)

Roc needs a recent enough version of Windows, and there is no arm64 download. Check the [supported systems](https://github.com/roc-lang/roc/blob/main/docs/supported-systems.md) before you install it.

## How to install Roc

1. Open a  **PowerShell Terminal** (you can press **Win + X → Terminal**).

2. Download and run the Roc installer script:

    ```powershell
    irm https://roc-lang.org/install_roc.ps1 | iex
    ```

    > If your PowerShell says scripts are blocked, run PowerShell **as Administrator** just for the install, or start it like this:
    >
    > ```powershell
    > powershell -ExecutionPolicy Bypass
    > ```

3. Close that PowerShell window and open a **new** one so the updated PATH is picked up.

4. In the new PowerShell, download and run Hello World:

    ```powershell
    curl.exe -OL https://raw.githubusercontent.com/roc-lang/roc/refs/heads/main/test/echo/hello.roc
    roc hello.roc
    ```

## Next Steps

- [Editor Setup](/editors)
- [Tutorial](/tutorial/)
- [Examples](https://www.roc-lang.org/examples)
- [Frequently Asked Questions](https://www.roc-lang.org/faq)
- [Practice Roc on Exercism](https://exercism.org/tracks/roc)
