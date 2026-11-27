# Zsh profile — Linux (Debian/Ubuntu)
#
# Reference copy. Install to ~/.zshrc, then keep machine-specific values
# (work paths, VPN gateway, API tokens) in ~/.zshalias, which is sourced
# at the end and never committed.

# Dedupe PATH entries
typeset -U path PATH

# History
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_REDUCE_BLANKS
setopt INTERACTIVE_COMMENTS

export PATH="$HOME/.local/bin:$PATH"


# Common
alias cls="clear"
alias oh="cd ~"
alias sdclean="sudo apt autoclean && sudo apt autoremove"
alias ls="eza --oneline --icons --grid --across"
alias els="eza --icons -F -H --group-directories-first --git -1"
alias ll='ls -lah'
alias lzd="lazydocker"
alias venvup="source .venv/bin/activate"


# Git
alias gs="git status"
alias gcl="git clone"
alias gcm="git commit -m"
alias lm="git checkout main && git pull"
alias gp="git pull && git push"
alias gplo="git pull origin"
alias ulc='git reset --soft HEAD~1'
alias gst="git stash"
alias pop="git stash pop"
alias gstapp="git stash apply"


# Bun
alias bx="bunx"
alias bi="bun install"
alias ba="bun add"
alias br="bun run"
alias brd="bun run dev"
alias brb="bun run build"
alias bu="bun update"
alias bre="bun remove"
alias bpm="bun pm"
alias brri="bun clean && bun i"
alias bfr="bun format:check && bun lint:fix"
alias buc="rm -rf node_modules dist .turbo .next .astro .eslintcache storybook-static pnpm-lock.yaml .tsbuildinfo bun.lock"


# Docker
alias dcb="docker compose build"
alias dcu="docker compose up -d"
alias dcd="docker compose down"


# Project shortcuts — rename to your own folders
alias o:work="cd ~/Work"
alias o:personal="cd ~/Personal"
alias o:proj1="cd ~/Work/ProjectA"
alias o:proj2="cd ~/Work/ProjectB"
alias o:stuff="cd ~/Personal/Stuff"
alias o:lab="cd ~/Personal/Lab"
alias o:download="cd ~/Downloads"


# File system tree
alias ..='cd ..'
alias ...='cd ../..'
alias ....="cd ../../.."


# APT
alias update="sudo apt-get update"
alias install="sudo nala install"
alias add="sudo add-apt-repository"
alias purge="sudo apt-get purge && sudo apt-get autoremove"
alias killport="f() { sudo kill -9 \$(lsof -t -i:\$1); }; f"


# Tooling
alias zclaude='claude --dangerously-skip-permissions'
alias clauded='claude --dangerously-skip-permissions'
alias tm='task-master'
alias taskmaster='task-master'
# AppImage needs --no-sandbox on Ubuntu 24.04 (AppArmor userns restriction)
alias paseo="$HOME/Downloads/Paseo-x86_64.AppImage --no-sandbox"


# Starship
eval "$(starship init zsh)"
export PATH="$HOME/.local/share/mise/shims:$PATH"
eval "$(~/.local/bin/mise activate zsh)"


# Completion and interactive plugins
autoload -Uz compinit && compinit -C
source ~/.zsh/fzf-tab/fzf-tab.zsh
export FZF_DEFAULT_COMMAND='fdfind --type f --hidden --exclude .git'
zstyle ':fzf-tab:complete:(cat|bat|batcat|less|vim|nano|zed):*' fzf-preview 'batcat --color=always --style=numbers --line-range :200 $realpath 2>/dev/null || eza -1 --icons --color=always $realpath'
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --icons --color=always $realpath'
ZSH_AUTOSUGGEST_MANUAL_REBIND=1
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
source ~/.zsh/zsh-autosuggestions/zsh-autosuggestions.zsh
source ~/.zsh/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh
# atuin: Ctrl+R search history, keep up-arrow default
command -v atuin >/dev/null && eval "$(atuin init zsh --disable-up-arrow)"


# Bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# pnpm
export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

# Rust
export PATH="$HOME/.cargo/bin:$PATH"
command -v rg > /dev/null && alias grep='rg'


# Extra binaries
export PATH="$HOME/Lab/fub/bin:$PATH"
export PATH="$HOME/.amp/bin:$PATH"
export PATH="$HOME/.opencode/bin:$PATH"


# Input method (fcitx5)
export XMODIFIERS=@im=fcitx
export QT_IM_MODULE=fcitx
export QT_IM_MODULES="wayland;fcitx"
export GLFW_IM_MODULE=ibus


# Local secrets (API tokens). Never committed.
[ -f "$HOME/.env" ] && export $(grep -v '^#' "$HOME/.env" | xargs)


# Shell helpers
source ~/.zshfn
# Machine-local aliases: work paths, VPN gateway, proxy tokens.
[ -f ~/.zshalias ] && source ~/.zshalias


claude_execute() {
  emulate -L zsh
  setopt NO_GLOB
  local query="$*"
  local prompt="You are a command line expert. The user wants to run a command but they don't know how. Here is what they asked: ${query}. Return ONLY the exact shell command needed. Do not prepend with an explanation, no markdown, no code blocks - just return the raw command you think will solve their query."
  local cmd

  cmd=$(claude --dangerously-skip-permissions --disallowedTools "Bash(*)" --model default -p "$prompt" --output-format text | tr -d '\000-\037' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')

  if [[ -z "$cmd" ]]; then
    echo "claude_execute: No command found"
    return 1
  fi

  echo -e "$ \033[0;36m$cmd\033[0m"
  echo -n "Press Enter to execute, or Ctrl+C to cancel..."
  read
  eval "$cmd"
}
alias ce="noglob claude_execute"
