# My Dotfiles

My personal collection of dotfiles and scripts to streamline the setup of a new Linux environment.

## 🚀 Installation

Run the following command to install the necessary tools and set up the environment:

```sh
curl -fsSL https://raw.githubusercontent.com/comchienlab/dotfiles/main/install.sh | bash
```

---

## ✨ Quick Commands

These are a series of "quick" commands to automate common developer tasks.

<details>
<summary><code>fsetup</code> - Quick Setup Operations</summary>

This script provides a menu-driven interface using `gum` to perform various setup tasks like updating the system, installing development tools, and setting up programming language environments.

To run, type the following command in your terminal:
```sh
fsetup
```
</details>

<details>
<summary><code>fgit</code> - Quick Git Operations</summary>

A script to simplify common Git workflows. It helps with tasks like adding, committing, and pushing changes, as well as more complex operations like rebasing and tagging.

To run, type the following command in your terminal:
```sh
fgit
```
</details>

---

## 🛠️ Installers & Utilities

A collection of scripts to install various tools and perform system utilities.

<details>
<summary><code>rclone-tool.sh</code> - Install rclone tool</summary>

Installs and configures [rclone](https://rclone.org/), a command-line program to manage files on cloud storage.

To install:
```sh
sudo curl -fsSL -o /usr/local/bin/cccrclone https://raw.githubusercontent.com/comchienlab/dotfiles/main/scripts/rclone/rclone-tool.sh && sudo chmod +x /usr/local/bin/cccrclone
```
</details>

<details>
<summary><code>font-installer.sh</code> - Install Google Fonts or Nerd Fonts</summary>

Interactive TUI (gum): pick Google Fonts or Nerd Fonts, fuzzy-search a family, choose the files, install to `~/.local/share/fonts`. Pass `google` or `nerd` to skip the first menu. Local .ttf/.otf files: the zsh function `fontin <file|dir>...`.

To run:
```sh
bash <(curl -fsSL https://raw.githubusercontent.com/comchienlab/dotfiles/main/scripts/fonts/font-installer.sh)
```
</details>


<details>
<summary><code>create_swap.sh</code> - Create Swap File</summary>

A script to create and enable a swap file on a Linux system, which is useful when the system runs out of physical RAM.

To run:
```sh
bash <(curl -fsSL https://raw.githubusercontent.com/comchienlab/dotfiles/main/scripts/linux/create_swap.sh)
```
</details>

<details>
<summary><code>debloat.sh</code> - Debloat System</summary>

This script helps in removing pre-installed software that you may not need, freeing up disk space and system resources.

To run:
```sh
bash <(curl -fsSL https://raw.githubusercontent.com/comchienlab/dotfiles/main/scripts/linux/debloat.sh)
```
</details>

<details>
<summary><code>vps_optimize.sh</code> - VPS Performance Tuning</summary>

Non-interactive tuning pipeline for low-spec VPS hosts: swap, sysctl, ulimits, UFW, fail2ban, systemd limits, unused service pruning, and a BBR check.

To run:
```sh
sudo bash <(curl -fsSL https://raw.githubusercontent.com/comchienlab/dotfiles/main/scripts/linux/vps_optimize.sh)
```
</details>

<details>
<summary><code>fub_clean.sh</code> - Ubuntu Cleanup Assistant</summary>

Interactive multi-select cleanup for Ubuntu: APT caches, journal logs, trash/temp files, browser and developer caches, snap/flatpak/docker pruning, and manual package purge. Includes a dry-run mode.

To run:
```sh
sudo bash <(curl -fsSL https://raw.githubusercontent.com/comchienlab/dotfiles/main/scripts/linux/fub_clean.sh)
```
</details>

<details>
<summary><code>certbot-kit.sh</code> - IP Certificate Setup</summary>

Issues Let's Encrypt certificates for **bare IP addresses** (no domain required), with auto-detection across multiple ACME clients and the 6-day shortlived profile.

To run:
```sh
sudo bash <(curl -fsSL https://raw.githubusercontent.com/comchienlab/dotfiles/main/scripts/linux/certbot-kit.sh)
```
</details>

<details>
<summary><code>qkbe.sh</code> - Backend Developer Assistant</summary>

Backend workflow helper: runs Flyway migrations and repairs, creates migration files, generates entity scaffolding (UML/DDL), and fixes migration order conflicts.

To run:
```sh
bash <(curl -fsSL https://raw.githubusercontent.com/comchienlab/dotfiles/main/templates/qkbe.sh)
```
</details>

---

## 👩‍🏫 9Router
Interactive menu (no args):
```sh
curl -fsSL http://st.changcomchien.workers.dev/9router | sudo bash
```

Direct subcommand (note `-s --` — required when passing args via pipe):
```sh
curl -fsSL https://raw.githubusercontent.com/comchienlab/dotfiles/main/scripts/llm/setup_9router.sh | sudo bash -s -- install
```

After install, the toolkit installs itself as `/usr/local/bin/9router`, so:
```sh
sudo 9router doctor      # weekly health check
sudo 9router update      # pull latest + redeploy
sudo 9router status      # one-screen summary
sudo 9router rollback    # restore previous build
```

---

## 🔀 CLIProxyAPI PLUS

All-in-one deployment for [CLIProxyAPIPlus](https://github.com/router-for-me/CLIProxyAPIPlus) on Ubuntu/Debian (amd64, arm64): Go binary + Caddy HTTPS + systemd service + UFW rules.

```sh
sudo bash <(curl -fsSL https://raw.githubusercontent.com/comchienlab/dotfiles/main/scripts/llm/setup_cliproxy.sh)
```

---

## ⚙️ Configuration Files

-   **Desktop theme:** one source of look, `theme/palette.toml`, rendered by `bin/theme-sync` into Hyprland, hyprlock, quickshell, Ghostty, GTK, fontconfig and cursor configs. Rules for anything new: `theme/DESIGN.md`. Fresh machine: `bash bootstrap.sh` (links config dirs with `bin/link.sh`).

This repository also includes configuration files for various tools to maintain a consistent development environment.

-   **Shell:** `config/shell/.zshrc`, `config/shell/.zshfn`, and `config/shell/starship.toml` for a customized and informative shell prompt.
-   **Machine-local shell config:** `.zshrc` sources `~/.zshalias` when it exists. Keep work paths, VPN gateways, and API tokens there — it is untracked, so machine-specific values survive a `fsetup` run that rewrites `~/.zshrc`.
-   **mise:** `config/mise/config.toml` — unified dev toolchain (Java, Maven, Node, Yarn, pnpm, Go, Rust, LazyDocker, shellcheck, pake-cli).
-   **Ghostty:** `config/ghostty/config` and `config/ghostty/custom.css` for the Ghostty terminal emulator.
-   **Zed:** `config/zed/settings.json` for the Zed code editor.

---

## 📁 Repository Layout

```
install.sh              bootstrap installer
bin/                    commands installed to ~/.local/bin (fgit, fsetup)
base/                   shared shell helpers sourced by other scripts
templates/              starters to copy into a project
scripts/linux/          Linux system utilities
scripts/llm/            AI proxy deployment kits
scripts/fonts/          Font installers (Nerd Fonts, Google Fonts)
scripts/rclone/         rclone tooling
config/                 desktop configs linked into ~/.config (hypr, quickshell, ghostty, gtk, fontconfig, icons); reference configs (shell, zed, mise)
theme/                  palette.toml (one source of look), DESIGN.md, templates/
```

### Writing a new script

`base/ui.sh` provides shared, policy-free helpers — colors, `command_exists()`, `gum_available()`, `ui_info`/`ui_success`/`ui_warn`/`ui_error`, and `ui_banner()`:

```sh
REPO_URL="https://raw.githubusercontent.com/comchienlab/dotfiles/main"
source <(curl -fsSL "$REPO_URL/base/ui.sh")
```

It never installs anything: each script keeps its own dependency policy. Start from a template in `templates/` — `tui-tool.sh` (interactive), `installer.sh` (`curl | bash`), or `server-setup.sh` (non-interactive).
