# My Dotfiles

Ubuntu + Hyprland desktop dotfiles, themed from one file, plus the CLI tools and scripts I use to set up dev machines and servers.

![Ghostty on the themed desktop](docs/screenshots/terminal.png)

## 🖥️ Desktop (Hyprland)

Hyprland with hyprlock, hypridle and hyprpaper; a quickshell bar with popups, notifications, a polkit agent and a power menu; Ghostty; GTK 3/4; fontconfig and the cursor. Every colour, font, size, icon glyph, spacing and motion value lives in one file: `theme/palette.toml`.

![bar](docs/screenshots/bar.png)

<p>
  <img src="docs/screenshots/notification.png" width="300" alt="notification card">
  <img src="docs/screenshots/power.png" width="450" alt="power menu">
</p>

![lock screen](docs/screenshots/lock.png)

### Set up a new machine

```sh
git clone https://github.com/comchienlab/dotfiles.git ~/Lab/dotfiles
cd ~/Lab/dotfiles
bash bootstrap.sh --dry-run   # show what would change
bash bootstrap.sh             # apt sources, packages, fonts, links, theme, user units, gsettings
```

Every step is idempotent and can run alone (`--only fonts`); `--no-gui` skips the steps that need a running session. Existing `~/.config` dirs are moved to `<dir>.pre-dotfiles.<date>`, and `bash bin/link.sh --undo` puts them back. Fonts, the cursor and wallpapers are not stored in the repo: `theme/assets.toml` lists them and `bin/assets-check` reports what is missing.

### Change the look

1. Edit a token in `theme/palette.toml`. A value for one machine only goes in `hosts/<hostname>.toml`.
2. Run `bin/theme-sync --reload`. It renders the Hyprland `$vars`, quickshell `palette.json`, Ghostty, GTK, fontconfig, Xresources and cursor files, then reloads Hyprland, quickshell and Ghostty.

The rendered files are gitignored, so never edit them. Read `theme/DESIGN.md` before you add anything visual. Checks: `bin/theme-sync --validate`, `bash tests/theme-roundtrip.sh`, `bash tests/privacy-scan.sh`.

---

## 🚀 CLI tools installation

`install.sh` installs the `fsetup` and `fgit` commands below to `~/.local/bin`:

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

-   **Desktop:** see the Desktop (Hyprland) section above.
This repository also includes configuration files for various tools to maintain a consistent development environment.

-   **Shell:** `config/shell/.zshrc`, `config/shell/.zshfn`, and `config/shell/starship.toml` for a customized and informative shell prompt.
-   **Machine-local shell config:** `.zshrc` sources `~/.zshalias` when it exists. Keep work paths, VPN gateways, and API tokens there — it is untracked, so machine-specific values survive a `fsetup` run that rewrites `~/.zshrc`.
-   **mise:** `config/mise/config.toml` — unified dev toolchain (Java, Maven, Node, Yarn, pnpm, Go, Rust, LazyDocker, shellcheck, pake-cli).
-   **Ghostty:** `config/ghostty/config`; its `custom.css` and tab icons are rendered from `theme/templates/ghostty/`.
-   **Zed:** `config/zed/settings.json` for the Zed code editor.

---

## 📁 Repository Layout

```
install.sh              CLI tools installer (fgit, fsetup)
bootstrap.sh            desktop setup for a fresh Ubuntu machine
bin/                    fgit, fsetup; theme-sync, link.sh, assets-check
base/                   shared shell helpers sourced by other scripts
templates/              starters to copy into a project
scripts/linux/          Linux system utilities
scripts/llm/            AI proxy deployment kits
scripts/fonts/          Font installers (Nerd Fonts, Google Fonts)
scripts/rclone/         rclone tooling
config/                 desktop configs linked into ~/.config (hypr, quickshell, ghostty, gtk, fontconfig, icons); reference configs (shell, zed, mise)
theme/                  palette.toml (one source of look), DESIGN.md, assets.toml, templates/
hosts/                  per-machine theme overrides
tests/                  theme roundtrip, look snapshot, privacy scan
docs/                   screenshots, plans
```

### Writing a new script

`base/ui.sh` provides shared, policy-free helpers — colors, `command_exists()`, `gum_available()`, `ui_info`/`ui_success`/`ui_warn`/`ui_error`, and `ui_banner()`:

```sh
REPO_URL="https://raw.githubusercontent.com/comchienlab/dotfiles/main"
source <(curl -fsSL "$REPO_URL/base/ui.sh")
```

It never installs anything: each script keeps its own dependency policy. Start from a template in `templates/` — `tui-tool.sh` (interactive), `installer.sh` (`curl | bash`), or `server-setup.sh` (non-interactive).
