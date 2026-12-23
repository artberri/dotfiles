# shellcheck shell=bash
#
# Shared bash config, linked to ~/.extend.bashrc and loaded from the
# machine's own ~/.bashrc (bash/setup adds that line).

# Guard against being loaded twice (e.g. from both ~/.bashrc and
# ~/.bash_profile). Not exported, so child shells load it again.
[ -n "${_EXTEND_BASHRC_LOADED:-}" ] && return
_EXTEND_BASHRC_LOADED=1

# --- Environment (all shells) ------------------------------------------------

# Prepend a directory to PATH if it exists and isn't already there.
path_prepend() {
	[ -d "$1" ] || return 0
	case ":$PATH:" in
	*":$1:"*) ;;
	*) PATH="$1:$PATH" ;;
	esac
}

if [ "$(uname -s)" = Darwin ]; then
	# Stock /bin/bash nags about zsh being the default shell.
	export BASH_SILENCE_DEPRECATION_WARNING=1

	for brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
		if [ -x "$brew" ]; then
			eval "$("$brew" shellenv)"
			break
		fi
	done
	unset brew
fi

# proto (proto/): Node.js and other tools, at each project's pinned version.
# Its shims must come before its bin folder.
_proto_home="${PROTO_HOME:-${XDG_DATA_HOME:+$XDG_DATA_HOME/proto}}"
_proto_home="${_proto_home:-$HOME/.proto}"
path_prepend "$_proto_home/bin"
path_prepend "$_proto_home/shims"
unset _proto_home

# cmux TUI on Linux (cmux/), installed into ~/.cmux/bin
path_prepend "$HOME/.cmux/bin"

path_prepend "$HOME/.local/bin"
path_prepend "$HOME/bin"
export PATH

export EDITOR="${EDITOR:-vim}"

# Everything below only applies to interactive shells.
[[ $- == *i* ]] || return

# --- History -----------------------------------------------------------------

HISTSIZE=50000
HISTFILESIZE=100000
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend
# Write each command to the history file as soon as it runs, so it survives
# crashes and shows up in other terminals.
PROMPT_COMMAND="history -a${PROMPT_COMMAND:+; $PROMPT_COMMAND}"

# --- Shell options -----------------------------------------------------------

shopt -s checkwinsize cdspell
# Bash 4+ only; ignored if the stock macOS bash reads this file.
shopt -s autocd globstar checkjobs 2>/dev/null

# --- Completion --------------------------------------------------------------

if [ -n "${HOMEBREW_PREFIX:-}" ] && [ -r "$HOMEBREW_PREFIX/etc/profile.d/bash_completion.sh" ]; then
	. "$HOMEBREW_PREFIX/etc/profile.d/bash_completion.sh"
elif [ -r /usr/share/bash-completion/bash_completion ]; then
	. /usr/share/bash-completion/bash_completion
fi

# yarn: complete root scripts, `yarn workspace <name>` and that workspace's
# scripts. Needs jq. Doesn't check for yarn itself: it's often put on PATH
# later (proto, volta, corepack) and a completion for a missing command is
# harmless.
if command -v jq >/dev/null 2>&1; then
	# ':' is a word break by default, which splits script names like engine:dev
	COMP_WORDBREAKS=${COMP_WORDBREAKS//:/}

	_yarn_monorepo_root() {
		local dir=$PWD
		while [[ $dir != / ]]; do
			if [[ -f $dir/package.json ]] && grep -q '"workspaces"' "$dir/package.json"; then
				echo "$dir"
				return
			fi
			dir=$(dirname "$dir")
		done
	}

	# Prints "<workspace name>\t<package.json path>" per workspace
	_yarn_workspaces() {
		local root=$1 pattern manifest
		local -a manifests=()
		while IFS= read -r pattern; do
			for manifest in "$root"/$pattern/package.json; do
				[[ -f $manifest ]] && manifests+=("$manifest")
			done
		done < <(jq -r '.workspaces | if type == "array" then .[] else .packages[] end' "$root/package.json" 2>/dev/null)
		((${#manifests[@]})) && jq -r 'select(.name) | "\(.name)\t\(input_filename)"' "${manifests[@]}" 2>/dev/null
	}

	_yarn_scripts_of() {
		jq -r '.scripts // {} | keys[]' "$1" 2>/dev/null
	}

	_yarn_complete() {
		local cur=${COMP_WORDS[COMP_CWORD]} root words=""
		COMPREPLY=()
		if ((COMP_CWORD == 1)); then
			[[ -f package.json ]] && words="$(_yarn_scripts_of package.json)"
			words+=" workspace"
		elif [[ ${COMP_WORDS[1]} == workspace ]] && ((COMP_CWORD <= 3)); then
			root=$(_yarn_monorepo_root)
			[[ -n $root ]] || return
			if ((COMP_CWORD == 2)); then
				words=$(_yarn_workspaces "$root" | cut -f1)
			else
				local manifest
				manifest=$(_yarn_workspaces "$root" | awk -F'\t' -v name="${COMP_WORDS[2]}" '$1 == name { print $2 }')
				[[ -n $manifest ]] && words=$(_yarn_scripts_of "$manifest")
			fi
		else
			return
		fi
		# shellcheck disable=SC2207
		COMPREPLY=($(compgen -W "$words" -- "$cur"))
	}
	complete -o default -F _yarn_complete yarn
fi

# --- GPG ---------------------------------------------------------------------

# Lets gpg ask for passphrases in this terminal when no GUI pinentry is set up
GPG_TTY="$(tty)"
export GPG_TTY

# --- Colors ------------------------------------------------------------------

if command -v dircolors >/dev/null 2>&1; then
	if [ -r "$HOME/.dircolors" ]; then
		eval "$(dircolors -b "$HOME/.dircolors")"
	else
		eval "$(dircolors -b)"
	fi
	alias ls='ls --color=auto'
else
	# BSD ls (macOS)
	export CLICOLOR=1
fi
alias grep='grep --color=auto'

export EZA_COLORS=di=34:bd=33:cd=33:so=31:ex=32:ur=33:uw=31:ux=32:ue=32:uu=33:gu=33:lc=31:df=32:sn=32:nb=32:nk=32:nm=32:ng=32:nt=32

# --- Aliases -----------------------------------------------------------------

if command -v eza >/dev/null 2>&1; then
	# --classify=auto, not -F: eza 0.23.5 reads the path after a bare -F as its
	# value. Works back to eza 0.18 (Ubuntu 24.04).
	alias ll='eza -al --classify=auto'
else
	alias ll='ls -alF'
fi
command -v duf >/dev/null 2>&1 && alias df='duf'
alias du='du -kh'
alias ..='cd ..'
alias ...='cd ../..'
# Restart the shell in place, e.g. after changing this file
alias reload='exec bash -l'
alias pn='pnpm'
# Personal projects live in ~/Pets on every machine
alias pets='cd "$HOME/Pets"'

# --- Functions ---------------------------------------------------------------

# Print PATH one entry per line
path() {
	tr ':' '\n' <<<"$PATH"
}

# Create a directory (and parents) and cd into it
mkd() {
	mkdir -p -- "$1" && cd -- "$1" || return
}

# Extract any common archive. tar detects the compression itself (GNU tar and
# macOS bsdtar alike).
extract() {
	if [ $# -eq 0 ]; then
		echo "Usage: extract <archive>..." >&2
		return 1
	fi
	local file
	for file in "$@"; do
		if [ ! -f "$file" ]; then
			echo "extract: '$file' is not a file" >&2
			return 1
		fi
		case "$file" in
		*.tar | *.tar.* | *.tgz | *.tbz | *.tbz2 | *.txz | *.tzst) tar -xf "$file" ;;
		*.zip | *.jar) unzip "$file" ;;
		*.7z) 7z x "$file" ;;
		*.rar) unrar x "$file" ;;
		*.gz) gunzip -k "$file" ;;
		*.bz2) bunzip2 -k "$file" ;;
		*.xz) xz -dk "$file" ;;
		*.zst) zstd -d "$file" ;;
		*.Z) uncompress "$file" ;;
		*)
			echo "extract: don't know how to extract '$file'" >&2
			return 1
			;;
		esac || return
	done
}

# Git. Most of these rely on aliases defined in ~/.gitconfig
# (p, h, ci, co, st, lg), see git/gitconfig.
alias g='git'
# Give `g` and `gco` git's completion. bash-completion loads git's completion
# lazily, so load it now (bash-completion 2.x; skipped where unavailable).
if declare -F __load_completion >/dev/null 2>&1 && __load_completion git 2>/dev/null &&
	declare -F __git_complete >/dev/null 2>&1; then
	__git_complete g __git_main
	__git_complete gco _git_checkout
fi
alias rebase='git fetch && git rebase origin/master'
alias stash='git stash'
alias unstash='git stash pop 0'
alias gp='g p'
alias gu='g h'
alias guf='g h --force'
alias ga='g add .'
alias gci='g ci -m'
alias gco='g co'
alias gcob='g co -b'
alias gs='g st'
alias gl='g lg -5'

# --- Prompt ------------------------------------------------------------------

# Installed and configured by starship/
command -v starship >/dev/null 2>&1 && eval "$(starship init bash)"

# --- bat ---------------------------------------------------------------------

# Installed and configured by bat/
if command -v bat >/dev/null 2>&1; then
	# Syntax-highlighted man pages. MANROFFOPT=-c keeps newer groff (Linux)
	# from emitting escape codes bat would show literally.
	export MANPAGER="sh -c 'col -bx | bat --language=man --plain'"
	export MANROFFOPT="-c"
	# Preview files while picking them with fzf's Ctrl-T
	export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:300 {} 2>/dev/null || ls -la {}'"
fi

# --- Fuzzy finder and smarter cd ---------------------------------------------

# fzf key bindings (Ctrl-R, Ctrl-T, Alt-C) and completion. `fzf --bash` only
# exists from 0.48; older apt versions ship the scripts separately.
if command -v fzf >/dev/null 2>&1; then
	if fzf_init="$(fzf --bash 2>/dev/null)"; then
		eval "$fzf_init"
	elif [ -r /usr/share/doc/fzf/examples/key-bindings.bash ]; then
		. /usr/share/doc/fzf/examples/key-bindings.bash
	fi
	unset fzf_init
fi

# zoxide hooks into PROMPT_COMMAND, so initialise it after starship
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"

# --- cmux TUI ----------------------------------------------------------------

# Name the workspace after the project folder: 💼 for projects in
# WORK_DIRECTORY (set in ~/.bashrc.local), 🏠 for personal ones. Names set by
# hand stay.
if [ -n "${CMUX_TUI_CLI:-}" ] && command -v jq >/dev/null 2>&1; then
	_cmux_name_workspace() {
		[ "$PWD" != "${_cmux_last_pwd:-}" ] || return 0
		_cmux_last_pwd=$PWD
		local icon project current work="${WORK_DIRECTORY:-/dev/null}"
		work="${work%/}"
		case "$PWD/" in
		"$work/"?*) icon='💼' project=${PWD#"$work/"} ;;
		"$HOME/Pets/"?*) icon='🏠' project=${PWD#"$HOME/Pets/"} ;;
		"$HOME/.dotfiles/"*) icon='🏠' project=dotfiles ;;
		*) return 0 ;;
		esac
		project="$icon ${project%%/*}"
		current=$("$CMUX_TUI_CLI" --json workspace caller show 2>/dev/null | jq -r '.name // empty')
		case "$current" in
		"$project") ;;
		workspace-[0-9]* | '💼 '* | '🏠 '*)
			"$CMUX_TUI_CLI" --quiet workspace caller rename --name "$project" >/dev/null 2>&1 || true
			;;
		esac
	}
	PROMPT_COMMAND="${PROMPT_COMMAND:+${PROMPT_COMMAND%;}; }_cmux_name_workspace"
fi

# Show the running command as the tab's name once it has run for a second.
if [ -n "${CMUX_TUI_TERMINAL_ID:-}" ] && [ -x "$HOME/.local/bin/cmux-tab-title" ]; then
	_cmux_tab_dir="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/cmux-tab-title-$(id -u)"
	_cmux_tab_state="$_cmux_tab_dir/$CMUX_TUI_TERMINAL_ID"
	[ -d "$_cmux_tab_dir" ] || mkdir -m 700 "$_cmux_tab_dir"
	_cmux_tab_started() {
		local token="$$.$RANDOM$RANDOM"
		printf '%s' "$token" >"$_cmux_tab_state.run"
		(
			sleep 1
			[ "$(cat "$_cmux_tab_state.run")" = "$token" ] || exit 0
			"$HOME/.local/bin/cmux-tab-title" shell
			[ "$(cat "$_cmux_tab_state.run")" = "$token" ] || "$HOME/.local/bin/cmux-tab-title" clear
		) </dev/null >/dev/null 2>&1 &
	}
	_cmux_tab_idle() {
		: >"$_cmux_tab_state.run"
		[ ! -f "$_cmux_tab_state" ] || "$HOME/.local/bin/cmux-tab-title" clear >/dev/null 2>&1 || true
	}
	PS0="${PS0:-}\$(_cmux_tab_started)"
	PROMPT_COMMAND="${PROMPT_COMMAND:+${PROMPT_COMMAND%;}; }_cmux_tab_idle"
fi

# --- Claude Code -------------------------------------------------------------

# No "Co-Authored-By: Claude" / "Generated with Claude Code" lines in repos
# under the folders listed in CLAUDE_NO_ATTRIBUTION_DIRS (colon-separated).
# Defaults to ~/Pets and this repo; ~/.bashrc.local, loaded later, can change
# it. Only applies when started from a shell.
CLAUDE_NO_ATTRIBUTION_DIRS="${CLAUDE_NO_ATTRIBUTION_DIRS:-$HOME/Pets:$HOME/.dotfiles}"
claude() {
	local dir IFS=:
	for dir in ${CLAUDE_NO_ATTRIBUTION_DIRS:-}; do
		case "$PWD/" in
		"${dir%/}/"*)
			command claude --settings '{"attribution":{"commit":"","pr":""}}' "$@"
			return
			;;
		esac
	done
	command claude "$@"
}

# cc: Claude Code with code mode. ccc: the same with the personal account,
# whose config (login, settings, history) lives in ~/.claude-personal, and my
# own plugins (sideline, the skills repo) loaded from their checkouts.
alias cc='CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1 claude'
alias ccc='CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1 CLAUDE_CONFIG_DIR="$HOME/.claude-personal" CLAUDE_CODE_PLUGIN_DIRS="$HOME/Pets/sideline/plugin:$HOME/Pets/skills" claude'

# --- Local overrides ---------------------------------------------------------

# Hand-written, machine-specific config (aliases, work shortcuts…). Never
# committed. Unlike ~/.bashrc, installers don't touch it.
if [ -f "$HOME/.bashrc.local" ]; then . "$HOME/.bashrc.local"; fi
