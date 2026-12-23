# .zshrc — mirrors ~/.bashrc (PATH, functions, prompt) for zsh.
# Portable: Fedora and Debian/Ubuntu paths for git-prompt and plugins.
# /etc/zshrc already sources /etc/profile.d/*.sh on Fedora.

# ── PATH helpers (same names as ~/.bashrc so ~/.bashrc.local works) ───
typeset -U path PATH            # zsh keeps PATH free of duplicates by itself

path_prepend() { [[ -d $1 ]] && path=("$1" $path); return 0 }
path_append()  { [[ -d $1 ]] && path+=("$1");      return 0 }
path_dedupe()  { : }            # no-op: typeset -U already does it

# Move every entry starting with $1 to the end of PATH, preserving order.
path_demote() {
    local -a keep move
    local entry
    for entry in $path; do
        if [[ $entry == "$1"* ]]; then move+=("$entry"); else keep+=("$entry"); fi
    done
    path=($keep $move)
}

# Last prepend wins, so ~/.local/bin ends up first.
path_prepend "$HOME/.npm-global/bin"
path_prepend "$HOME/bin"
path_prepend "$HOME/.novo/bin"
path_prepend "$HOME/.local/bin"
export PATH

# ── History ───────────────────────────────────────────────────────────
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt share_history hist_ignore_dups hist_ignore_space

# ── Completion and keys ───────────────────────────────────────────────
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
bindkey -e

# Keys bash gets from /etc/inputrc but zsh's emacs keymap leaves unbound —
# without these, Ctrl-Arrow prints ";5D" etc. Sequences cover kitty, tmux
# and WSL terminals.
bindkey '^[[1;5C' forward-word          # Ctrl-Right
bindkey '^[[1;5D' backward-word         # Ctrl-Left
bindkey '^[[1;3C' forward-word          # Alt-Right
bindkey '^[[1;3D' backward-word         # Alt-Left
bindkey '^[[H'    beginning-of-line     # Home
bindkey '^[[1~'   beginning-of-line     # Home (tmux)
bindkey '^[[F'    end-of-line           # End
bindkey '^[[4~'   end-of-line           # End (tmux)
bindkey '^[[3~'   delete-char           # Delete
bindkey '^[[3;5~' kill-word             # Ctrl-Delete
bindkey '^H'      backward-kill-word    # Ctrl-Backspace
# Word jumps stop at / . - like bash, instead of skipping whole paths.
WORDCHARS='_'

# ── Functions ─────────────────────────────────────────────────────────
# Render a markdown file to HTML and open it in the browser.
md() {
    local in="$1"
    [[ -z $in ]] && { echo "Usage: md <file.md>"; return 2; }
    [[ ! -f $in ]] && { echo "File not found: $in"; return 1; }
    command -v pandoc >/dev/null || { echo "pandoc is not installed"; return 1; }

    local base="${in:t}"
    local out="${TMPDIR:-/tmp}/${base%.*}.html"
    pandoc "$in" -o "$out" || return 1
    open_file "$out"
}

# Open a file in the desktop's default application (WSL-aware).
open_file() {
    if command -v wslview >/dev/null 2>&1; then
        wslview "$1" >/dev/null 2>&1 &!
    elif grep -qi microsoft /proc/version 2>/dev/null && command -v explorer.exe >/dev/null 2>&1; then
        explorer.exe "$(wslpath -w "$1")" >/dev/null 2>&1 &!
    elif command -v xdg-open >/dev/null 2>&1; then
        xdg-open "$1" >/dev/null 2>&1 &!
    else
        echo "no opener found; file is at: $1"
    fi
}

# ── Machine-specific (shared with bash) ───────────────────────────────
[[ -f ~/.bashrc.local ]] && source ~/.bashrc.local

# ── Prompt: user@host:cwd (branch) $ — same colours as ~/.bashrc ──────
for _gp in /usr/share/git-core/contrib/completion/git-prompt.sh \
           /usr/lib/git-core/git-sh-prompt; do
    [[ -f $_gp ]] && { source "$_gp"; break; }
done
unset _gp
GIT_PS1_SHOWCOLORHINTS=1
_prompt_base='%B%F{green}%n@%m%f%b:%B%F{blue}%~%f%b'
if (( $+functions[__git_ps1] )); then
    precmd() { __git_ps1 "$_prompt_base" ' %(!.#.$) ' }
else
    PROMPT="$_prompt_base %(!.#.\$) "
fi

# ── fzf: Ctrl-R history, Ctrl-T insert path, Alt-C cd ─────────────────
# fzf >= 0.48 has `fzf --zsh`; older Debian/Ubuntu packages ship scripts instead.
if command -v fzf >/dev/null; then
    if fzf --zsh >/dev/null 2>&1; then
        source <(fzf --zsh)
    else
        for _f in /usr/share/doc/fzf/examples/key-bindings.zsh \
                  /usr/share/doc/fzf/examples/completion.zsh; do
            [[ -f $_f ]] && source "$_f"
        done
        unset _f
    fi
    command -v fd >/dev/null && export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
    command -v fdfind >/dev/null && export FZF_DEFAULT_COMMAND='fdfind --type f --hidden --exclude .git'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
    export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border'
    export FZF_CTRL_T_OPTS="--preview 'head -100 {}'"
    export FZF_ALT_C_OPTS="--preview 'ls -la {}'"
fi

# ── Plugins (syntax highlighting must be last) ────────────────────────
[[ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] &&
    source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] &&
    source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Muted colours for valid commands, so they don't compete with the green
# user@host / branch in the prompt (default is plain fg=green).
# 256-colour palette: 108 = soft sage green; try 65 (darker) or 151 (paler).
for _s in command builtin alias suffix-alias global-alias function precommand hashed-command; do
    ZSH_HIGHLIGHT_STYLES[$_s]='fg=108'
done
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=167'   # muted red; default fg=red,bold. Try 131 (darker) or 174 (paler)
unset _s
