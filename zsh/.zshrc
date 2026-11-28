# =============================================================================
# zshrc -- interactive shells only.
#
# Anything needed by *every* zsh process (scripts, `zsh -c`, editor subshells)
# belongs in ~/.zshenv instead -- a slow call there taxes the whole machine.
#
# Startup budget: ~110ms. Before adding an `eval "$(tool init zsh)"`, time it;
# anything over ~20ms should be cached to a file (see the hermes/wt blocks).
# Profile with:  PS4=$'+%D{%s.%6.}|%N:%i> ' zsh -ixc exit
#
# ZLE widget plugins (autosuggestions, syntax-highlighting) load at the BOTTOM
# of this file -- they must wrap every widget that other tools add.
# =============================================================================

# --- Completions -------------------------------------------------------------
# Run compinit's security audit (compaudit, ~15ms) at most once per 24h; take
# the `-C` fast path otherwise. See the GOTCHA note by the cache blocks below
# for why this is an array assignment and not `[[ -n ~/.zcompdump(#qN.mh+24) ]]`.
autoload -Uz compinit
_zcompdump_stale=( ~/.zcompdump(N.mh+24) )
if [[ ! -s ~/.zcompdump || -n $_zcompdump_stale ]]; then
  compinit
else
  compinit -C
fi
unset _zcompdump_stale
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.zsh/cache

# --- Core environment --------------------------------------------------------
export EDITOR=/opt/homebrew/bin/nvim
export STARSHIP_CONFIG=~/.config/starship/starship.toml

# --- History -----------------------------------------------------------------
HISTFILE=$HOME/.zhistory
SAVEHIST=50000
HISTSIZE=50000
setopt share_history
setopt hist_expire_dups_first
setopt hist_ignore_dups
setopt hist_verify

# --- Aliases: git ------------------------------------------------------------
alias ga='git add'
alias gc='git commit'
alias gp='git push'
alias gs='git status'
alias gcmsg='git commit -m'
alias gd='git diff'
# Functions, not aliases: the subject width is computed from $COLUMNS at call time.
# %<(N,trunc) cuts the subject with ".." so lines never wrap; less -S chops
# anything still too long (e.g. many branch decorations).
unalias gl gll 2>/dev/null
function gl() {
  local w=$(( COLUMNS > 70 ? COLUMNS - 50 : 20 ))
  git -c core.pager='less -S' log --graph --abbrev-commit --decorate --all \
    --format="format:%C(bold blue)%h%C(reset) - %C(bold green)(%ar)%C(reset) %C(white)%<($w,trunc)%s%C(reset) %C(dim white)- %an%C(reset)%C(auto)%d%C(reset)" "$@"
}
function gll() {
  local w=$(( COLUMNS > 60 ? COLUMNS - 35 : 20 ))
  git -c core.pager='less -S' log --graph --abbrev-commit --decorate \
    --format="format:%C(bold blue)%h%C(reset) - %C(bold cyan)%aD%C(reset) %C(bold green)(%ar)%C(reset)%C(auto)%d%C(reset)%n          %C(white)%<($w,trunc)%s%C(reset) %C(dim white)- %an%C(reset)" "$@"
}
alias gco='git checkout'
alias gpl='~/dotfiles/scripts/git-pull.sh'
# lowercase: `Lazygit` only resolves because APFS is case-insensitive
alias lg='lazygit'

# --- Aliases: herdr sessions (spaces in ~/.config/herdr/spaces.conf) ---------
alias hm='herdr-up maul'
alias hp='herdr-up personal'
alias hw='herdr-up work'

# --- Aliases: hunk (diff review) ---------------------------------------------
# Mirrors the `git hd` / `git hs` aliases in ~/.gitconfig. Prefer these: the git
# ones go through the pager, so they can't show untracked files.
alias hd='hunk diff'             # working tree, or `hd <ref>` to compare
alias hds='hunk diff --staged'   # what a commit would capture
alias hsh='hunk show'            # last commit, or `hsh <ref>`

# --- Aliases: Claude / scripts -----------------------------------------------
alias csd='CLAUDE_ACCOUNT=personal claude --dangerously-skip-permissions'
alias csdw='CLAUDE_ACCOUNT=work claude --dangerously-skip-permissions'
alias cl='tmux-claude-picker'
alias report='~/dotfiles/scripts/daily-report.sh'
alias kill-port='~/dotfiles/scripts/kill-port.sh'
alias model='model-router'
alias ed='emeraldian-daily'   # shadows /bin/ed; use \ed or /bin/ed for the editor
alias ew='emeraldian-weekly'
alias en='emeraldian-new'

# pi lives in its own prefix (~/.local/pi) with a brew-node shim, deliberately
# outside fnm. Update via this, never a bare `npm i -g` -- that reinstalls it
# into the active fnm node version and the version roulette starts again.
alias pi-update='~/dotfiles/scripts/pi-update.sh'

# --- Aliases: navigation & safety --------------------------------------------
alias ..='cd ..'
alias ...='cd ../..'

alias mv='mv -i'   # prompt before clobbering
alias cp='cp -i'

# eza is a better ls
alias ls="eza --icons=always"
alias lt="eza --tree --level=2 --icons=always --git"

# --- Key bindings ------------------------------------------------------------
bindkey '^[[A' history-search-backward   # Up: search history by current prefix
bindkey '^[[B' history-search-forward

# --- fzf ---------------------------------------------------------------------
source <(fzf --zsh)
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

# rg respects .gitignore and skips binaries, so it makes a better file source
type rg &>/dev/null && export FZF_DEFAULT_COMMAND='rg --files'

# Single source of truth -- catppuccin mocha colours plus layout.
# (These were previously split across two assignments; the second silently
#  clobbered the first, so --height/--border/--layout never took effect.)
export FZF_DEFAULT_OPTS=" \
--color=bg+:#313244,bg:#1e1e2e,spinner:#f5e0dc,hl:#f38ba8 \
--color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc \
--color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 \
--color=selected-bg:#45475a \
--height 50% --border --layout=reverse \
--multi"

# --- zoxide (better cd) ------------------------------------------------------
eval "$(zoxide init zsh)"
alias cd="z"

# --- yazi (terminal file explorer) -------------------------------------------
# Use `y` rather than `yazi`: this wrapper cd's the shell to wherever you
# quit with `q`. Press `Q` to quit *without* changing directory.
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}

# --- Prompt & history search -------------------------------------------------
eval "$(starship init zsh)"          # ~10ms; `starship timings` if it ever drags

# atuin (only where installed)
if [[ -s "$HOME/.atuin/bin/env" ]]; then
  . "$HOME/.atuin/bin/env"
  eval "$(atuin init zsh)"           # rebinds Up/Ctrl-R to atuin's history
fi

# --- PATH --------------------------------------------------------------------
[[ -d ~/.console-ninja/.bin ]] && PATH=~/.console-ninja/.bin:$PATH

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"


# pnpm
export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end

# >>> conda initialize (lazy loaded for faster shell startup) >>>
# Only defined where Anaconda is installed.
if [[ -x /opt/anaconda3/bin/conda ]]; then
conda() {
  unfunction conda
  __conda_setup="$('/opt/anaconda3/bin/conda' 'shell.zsh' 'hook' 2> /dev/null)"
  if [ $? -eq 0 ]; then
    eval "$__conda_setup"
  else
    if [ -f "/opt/anaconda3/etc/profile.d/conda.sh" ]; then
      . "/opt/anaconda3/etc/profile.d/conda.sh"
    else
      export PATH="/opt/anaconda3/bin:$PATH"
    fi
  fi
  unset __conda_setup
  conda "$@"
}
fi
# <<< conda initialize <<<

# fnm (Node version manager). NOT cacheable: `fnm env` mints a per-shell
# multishell symlink dir each run, so a cached copy would break version switching.
eval "$(fnm env --use-on-cd --shell zsh)"

# mise after fnm: in a repo with a mise.toml (gigover), mise puts its tools
# first on PATH; everywhere else fnm still picks the node.
command -v mise >/dev/null && eval "$(mise activate zsh)"

export PATH=$PATH:$HOME/go/bin

# try.rb shell integration (inlined -- `try.rb init` spawns ruby, ~100ms per shell)
# This is the verbatim output of `~/.local/try.rb init`; re-run that if try.rb's init changes.
# Only defined where try.rb is installed.
if [[ -f "$HOME/.local/try.rb" ]]; then
try() {
  script_path="$HOME/.local/try.rb"
  cmd=$(/usr/bin/env ruby "$script_path" cd --path "$HOME/src/tries" "$@" 2>/dev/tty)
  rc=$?
  if [ $rc -eq 0 ]; then
    case "$cmd" in
      *" && "*) eval "$cmd" ;;
      *) printf %s "$cmd" ;;
    esac
  else
    printf %s "$cmd"
  fi
}
fi


# --- Cached tool integrations ------------------------------------------------
# Pattern: `tool init`/`completion` output is static, so write it once and source
# the file. To force a refresh: rm the cache file and open a new shell.
#
# GOTCHA -- staleness check. `[[ -n file(N.md+14) ]]` looks right but is ALWAYS
# TRUE: [[ ]] never performs filename generation, so the pattern is just a
# non-empty string. The glob must be expanded via an array assignment, and the
# path must be a LITERAL -- zsh does not glob words that came from a parameter
# expansion, so `$cache(N.md+14)` silently fails the same way.
# Qualifier: N = no error if unmatched, .= plain file, md+14 = mtime >14 days.

# Hermes Agent completion (`hermes completion zsh` costs ~240ms uncached)
_stale=( ~/.cache/hermes-completion.zsh(N.md+14) )
if [[ ! -s ~/.cache/hermes-completion.zsh || -n $_stale ]]; then
  mkdir -p ~/.cache
  command -v hermes >/dev/null 2>&1 && hermes completion zsh > ~/.cache/hermes-completion.zsh 2>/dev/null
fi
[[ -s ~/.cache/hermes-completion.zsh ]] && source ~/.cache/hermes-completion.zsh

alias h='hermes chat'
alias hs='hermes status'

# worktrunk shell integration (`wt config shell init` costs ~20ms uncached)
if command -v wt >/dev/null 2>&1; then
  _stale=( ~/.cache/wt-init.zsh(N.md+14) )
  if [[ ! -s ~/.cache/wt-init.zsh || -n $_stale ]]; then
    mkdir -p ~/.cache
    command wt config shell init zsh > ~/.cache/wt-init.zsh 2>/dev/null
  fi
  [[ -s ~/.cache/wt-init.zsh ]] && source ~/.cache/wt-init.zsh
fi

# varlock completion (`varlock complete zsh` costs ~55ms uncached)
if command -v varlock >/dev/null 2>&1; then
  _stale=( ~/.cache/varlock-completion.zsh(N.md+14) )
  if [[ ! -s ~/.cache/varlock-completion.zsh || -n $_stale ]]; then
    mkdir -p ~/.cache
    varlock complete zsh > ~/.cache/varlock-completion.zsh 2>/dev/null
  fi
  [[ -s ~/.cache/varlock-completion.zsh ]] && source ~/.cache/varlock-completion.zsh
fi

# Cloudflare cf completion (node CLI, cached like varlock)
if command -v cf >/dev/null 2>&1; then
  _stale=( ~/.cache/cf-completion.zsh(N.md+14) )
  if [[ ! -s ~/.cache/cf-completion.zsh || -n $_stale ]]; then
    mkdir -p ~/.cache
    cf complete zsh > ~/.cache/cf-completion.zsh 2>/dev/null
  fi
  [[ -s ~/.cache/cf-completion.zsh ]] && source ~/.cache/cf-completion.zsh
fi
unset _stale
###-begin-npm-completion-###
#
# npm command completion script
#
# Installation: npm completion >> ~/.bashrc  (or ~/.zshrc)
# Or, maybe: npm completion > /usr/local/etc/bash_completion.d/npm
#

if type complete &>/dev/null; then
  _npm_completion () {
    local words cword
    if type _get_comp_words_by_ref &>/dev/null; then
      _get_comp_words_by_ref -n = -n @ -n : -w words -i cword
    else
      cword="$COMP_CWORD"
      words=("${COMP_WORDS[@]}")
    fi

    local si="$IFS"
    if ! IFS=$'\n' COMPREPLY=($(COMP_CWORD="$cword" \
                           COMP_LINE="$COMP_LINE" \
                           COMP_POINT="$COMP_POINT" \
                           npm completion -- "${words[@]}" \
                           2>/dev/null)); then
      local ret=$?
      IFS="$si"
      return $ret
    fi
    IFS="$si"
    if type __ltrim_colon_completions &>/dev/null; then
      __ltrim_colon_completions "${words[cword]}"
    fi
  }
  complete -o default -F _npm_completion npm
elif type compdef &>/dev/null; then
  _npm_completion() {
    local si=$IFS
    compadd -- $(COMP_CWORD=$((CURRENT-1)) \
                 COMP_LINE=$BUFFER \
                 COMP_POINT=0 \
                 npm completion -- "${words[@]}" \
                 2>/dev/null)
    IFS=$si
  }
  compdef _npm_completion npm
elif type compctl &>/dev/null; then
  _npm_completion () {
    local cword line point words si
    read -Ac words
    read -cn cword
    let cword-=1
    read -l line
    read -ln point
    si="$IFS"
    if ! IFS=$'\n' reply=($(COMP_CWORD="$cword" \
                       COMP_LINE="$line" \
                       COMP_POINT="$point" \
                       npm completion -- "${words[@]}" \
                       2>/dev/null)); then

      local ret=$?
      IFS="$si"
      return $ret
    fi
    IFS="$si"
  }
  compctl -K _npm_completion npm
fi
###-end-npm-completion-###

# whoop-cli credentials (file lives outside dotfiles, chmod 600)
[ -f "$HOME/.config/whoop-cli/env" ] && source "$HOME/.config/whoop-cli/env"

[[ "$TERM_PROGRAM" == "kiro" ]] && . "$(kiro --locate-shell-integration-path zsh)"

# life-os terminal client (bun run life today|sources|query|ask)
alias life='bun run --cwd ~/personal/life-os life'

# scaffold a new project with the TS7 + oxc toolchain
# newproj <name> [--preset bun-lib|hono|vite-react] [--no-git] [--no-install]
alias newproj='bun ~/dotfiles/scripts/newproj.ts'

# Run the gigover Java backend locally (needs JDK 17; local-only, never pushed)
gigback() { cd ~/work/gigover-backend && JAVA_HOME=$(/usr/libexec/java_home -v 17 -a arm64) mvn jetty:run; }

# Pull upstream backend changes from Bitbucket, preserving local edits (never pushes)
gigpull() {
  local d=~/work/gigover-backend
  if [ -n "$(git -C "$d" status --porcelain)" ]; then
    git -C "$d" stash && git -C "$d" pull && git -C "$d" stash pop
  else
    git -C "$d" pull
  fi
}

# =============================================================================
# ZLE widget plugins -- KEEP THIS BLOCK LAST.
#
# Both plugins work by wrapping ZLE widgets, so they must load *after* every
# tool that installs one (fzf, zoxide, atuin, fnm, npm completion above).
# Loading them earlier -- as this file did until now -- leaves the widgets those
# tools add unhighlighted and without suggestions.
#
# Order within the block matters too: the catppuccin theme populates
# ZSH_HIGHLIGHT_STYLES and must be set before syntax-highlighting activates,
# and syntax-highlighting must be the very last thing sourced.
# =============================================================================
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source ~/dotfiles/zsh/catppuccin_mocha-zsh-syntax-highlighting.zsh
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Hermes Agent command
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac

# bun completions are sourced in the bun block above

# opencode
export PATH="$HOME/.opencode/bin:$PATH"

# Claude account router: ~/work → ~/.claude-work (Maul), else ~/.claude (personal)
export PATH="$HOME/dotfiles/claude/accounts/bin:$PATH"
