# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

This is a dotfiles repository containing shell scripts and configuration files for automating development environment setup on Linux and macOS systems. The repository focuses on system automation, developer productivity tools, and configuration management.

## Key Commands and Scripts

### Main Interactive Scripts
- `fsetup` - Interactive menu-driven setup operations (system packages, desktop apps, development tools)
- `fgit` - Git workflow automation with branch management, commits, stash operations

### Installation and Setup
- `./install.sh` - Bootstrap script that installs the main `f*` commands to `~/.local/bin`
- `bash <(curl -fsSL https://raw.githubusercontent.com/comchienlab/dotfiles/main/install.sh)` - Remote installation

### Platform-Specific Scripts
- `templates/qkbe.sh` - Backend developer assistant (Flyway migrations, entity scaffolding)

### Utilities
- `scripts/linux/create_swap.sh` - Linux swap file creation
- `scripts/linux/debloat.sh` - Remove unnecessary system packages
- `scripts/rclone/rclone-tool.sh` - Cloud storage management tool installer
- `scripts/fonts/font-installer.sh [google|nerd]` - Google Fonts / Nerd Fonts installer

## Development and Testing

### Script Validation
- All shell scripts should be validated with `shellcheck` before committing
- Test scripts manually: `bash path/to/script.sh`
- No automated test framework is configured

### Dependencies
- **Required**: `gum` (interactive CLI components) - scripts auto-install if missing
- **Optional**: Various package managers (brew, apt, snap) depending on platform

## Theme & Desktop (one source of look)

- The desktop look (Hyprland, hyprlock, hyprpaper, quickshell, Ghostty, GTK, fontconfig, cursor) comes from ONE file: `theme/palette.toml`. Machine values (wallpaper paths) go in `hosts/<hostname>.toml`.
- Read `theme/DESIGN.md` before you add or change anything visual. It says which token to use and why, and how to add a new app.
- `bin/theme-sync` renders the palette into gitignored files (`config/**/palette.*`, ghostty `custom.css` + tab svgs, gtk `settings.ini`, icons `index.theme`, `x11/Xresources`). Never edit those files; edit the palette or `theme/templates/` and re-run it (`--reload` reloads Hyprland and Ghostty).
- Never write a literal colour, font name or size into a source config: add a token, then consume it.
- `bin/link.sh` links whole config dirs into `~/.config` (`--check`, `--undo`); `bootstrap.sh` sets up a fresh machine (`--dry-run`, `--no-gui`).
- Checks: `tests/theme-roundtrip.sh`, `tests/look-snapshot.sh`, `tests/privacy-scan.sh` (public repo), `bin/assets-check` (fonts, cursor, wallpapers are referenced, never committed).

## Configuration Files

### Terminal and Editor Configurations
- `config/ghostty/config` - Ghostty terminal emulator settings (fonts, keybindings, appearance)
- `config/ghostty/custom.css` - Ghostty window styling, rendered from `theme/templates/ghostty/custom.css` (gitignored)
- `config/zed/settings.json` - Zed editor configuration (fonts, themes, assistant settings)

### Shell Environment
- Scripts configure zsh with starship prompt, autosuggestions, and syntax highlighting
- Git aliases and configuration are set up automatically

## Architecture Notes

### Script Structure
- All interactive scripts use `gum` for consistent UI/UX
- Modular design with functions for reusable operations
- Color-coded output for different message types (success, error, info)
- Confirmation prompts before destructive operations

### Platform Detection
- Scripts detect OS type (`darwin` for macOS, Linux distributions)
- Package manager detection (brew, apt, snap)
- Architecture awareness for downloading platform-specific binaries

### Error Handling
- Scripts validate prerequisites before execution
- Graceful failure with informative error messages
- Rollback capabilities where applicable

## Workflow Patterns

### Git Operations (fgit.sh)
- Branch naming convention: `type/description` (e.g., `feat/user-auth`, `fix/bug-123`)
- Conventional commits with emoji support
- Integration with remote repositories and pull requests

### System Setup (fsetup.sh)
- Modular installation options via interactive menus
- Development environment setup (unified dev toolchain via mise)
- Package management and system optimization

### Commit Conventions (fgit.sh)
- Conventional commit format: `type(scope): emoji - description`
- Gitmoji integration for visual commit history
- Automatic staging and push workflows