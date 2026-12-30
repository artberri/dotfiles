# AGENTS.md

Guidance for AI coding agents (Claude Code, Codex, Copilot, Cursor…) working in this repository.

## What this repo is

Personal dotfiles for [@artberri](https://github.com/artberri), used on **macOS and Linux** machines. It holds configuration files plus the scripts that install them into `$HOME`. It is the successor of the archived [artberri/devenv](https://github.com/artberri/devenv) (Ansible, Ubuntu-only), so don't reintroduce Ansible unless asked.

When a task requires choosing a structure or a new tool, propose the options with trade-offs and ask before committing to one. Once decided, document it in this file.

## Decisions

- **Install tooling: our own symlink script** (`./install` at the repo root). No GNU Stow, chezmoi, Ansible or other dotfile managers. The script:
  - symlinks repo files into `$HOME` (edits in the repo are live);
  - must only need what ships with a stock macOS or Linux install (Bash 3.2-compatible, POSIX utilities);
  - handles OS differences itself (see below);
  - moves any existing target it replaces to `~/.dotfiles-backup/<timestamp>/<path relative to $HOME>` (never next to the original, where tools reading a whole folder would pick it up), and is safe to re-run.
- **Repo layout: one folder per tool.** A top-level folder is a tool when it contains a `links` file, a `packages` file and/or an executable `setup` (`cli/` has only `packages`; `macos/` only `setup` plus its `defaults` list; `gnome/` has `setup` plus its `settings` list, links the Run or raise config, and installs GNOME Sushi):

  ```text
  bash/
    links          # what to symlink, one entry per line
    packages       # optional, what to install, one package per line
    extend.bashrc  # config files, named without the leading dot
    setup          # optional, executable, idempotent hook run after linking
  ```

  `links` format (whitespace-separated, `#` comments, paths without spaces):

  ```text
  <source relative to the tool folder>  <target relative to $HOME>  [macos|linux]
  ```

  `packages` format (`#` comments):

  ```text
  <brew name>  [apt=<name>|apt=-]  [cmd=<command>]  [os=macos|linux]
  ```

  `apt=` sets the apt name when it differs (`-` = not in apt, with a warning). `cmd=` skips the package if that command is already on PATH, however it was installed. `os=` limits it to one OS, silently (e.g. macOS-only casks).

  The optional third column of `links` restricts an entry to one OS. `setup` hooks get `DOTFILES_DIR` and `DOTFILES_OS` (`macos`/`linux`) in the environment. Hooks may change system state (install packages, `chsh`), so never run them while testing unless the user asks; use `./install --no-setup` or `--dry-run`.
- **Machine-owned rc files are never symlinked.** `~/.bashrc`, `~/.bash_profile`, `~/.gitconfig` and `~/.ssh/config` stay regular files on each machine, because tool installers write to them and those changes must not dirty this repo. Shared config lives in files they load: `~/.extend.bashrc` (sourced from `~/.bashrc`, a line added by `bash/setup`) and `~/.config/git/config` (read by git alongside `~/.gitconfig`, which wins). `~/.ssh/config` includes `~/.ssh/dotfiles.conf` at its **end** (ssh uses the first value it finds, so shared defaults must come last; host entries never go in the repo). Hand-written machine-specific shell config goes in `~/.bashrc.local`, which `bash/setup` creates empty if missing and `extend.bashrc` sources last. Follow the same pattern for new tools: link a file the tool *includes*, not the file installers edit.
- **Packages: Homebrew on macOS, apt on Ubuntu.** Ubuntu is the only Linux supported and tested (24.04 and 26.04 in CI); Debian was dropped in December 2026. No Homebrew on Linux. Other distros get a warning listing what to install by hand, and the rest of the install still runs. Homebrew names may be formulae or casks (e.g. `ghostty`). `./install` installs all tools' missing packages in one batch before linking (skip with `--no-packages`), and only runs `apt-get update` when the index is over a day old. When a package isn't in a release's apt (e.g. starship on Ubuntu 24.04), the tool's `setup` hook may fall back to the project's official installer into `~/.local/bin`, without sudo. Configs must keep working when an optional package is missing (see "Check that a command exists" below).
- **Commit signing: GPG, per identity.** `commit.gpgsign` and `user.signingkey` live in the machine's identity files (included from `~/.gitconfig`), never in `git/gitconfig`: a machine without keys must still be able to commit. `gpg/` only installs GnuPG and, on macOS, points gpg-agent at `pinentry-mac` (one managed line in the machine-owned `~/.gnupg/gpg-agent.conf`). README has the new-machine steps; keep them current.
- **`dot` command** (`dot/dot`, linked to `~/.local/bin/dot`): `update`, `install`, `unlink` (= `./install --unlink`), `doctor`, `dir`. `doctor` must report nothing right after a fresh install (CI checks it), so don't make it flag things install can't fix.
- **Claude Code: link hand-written files, merge settings.** `claude/` links `CLAUDE.md`, `keybindings.json`, commands and our own plugins into both config folders, `~/.claude` (default account, `cc`) and `~/.claude-personal` (personal account, `ccc`, via `CLAUDE_CONFIG_DIR`); keep the two halves of `claude/links` in step. Our plugins live in `claude/plugins/` and link into each folder's `skills/`, where Claude Code loads them as `<name>@skills-dir` with no install step or marketplace. Each folder's `settings.json` is machine-owned (secrets in `env`, work plugins, rewritten by `/config`); `claude/setup` merges `claude/settings.json` into both with `jq` (`$current * $shared`), and `claude/settings.personal.json` on top into `~/.claude-personal` only. Only put portable preferences and official-marketplace plugins in `claude/settings.json`: `~/.claude` may be a work account, so anything for my own skills and plugins goes in `settings.personal.json` (and `CLAUDE_CODE_PLUGIN_DIRS` in the `ccc` alias). Never version `~/.claude.json`, history, transcripts or other state. This repo's `.claude/settings.json` turns off Claude's co-author lines; don't add them to commits here.
- **Third-party agent skills: a list, installed by the skills CLI.** `skills/list` holds `source skill` pairs; `skills/setup` installs the missing ones for Claude Code only (`--agent claude-code --copy`), into both config folders (`CLAUDE_CONFIG_DIR`), with the CLI pinned and run through `npx --yes`. No Node means a warning and a skip, never a failure. Don't version the CLI's global lock (`~/.agents/.skill-lock.json`): the CLI rewrites it and can't restore from it. Our own skills and plugins are linked from `claude/` instead.
- **Node.js: proto, never a system Node.** `proto/` installs proto (Homebrew on macOS; official installer into `~/.proto` with `--no-modify-profile` on Linux) and pins Node LTS (exact version) and its bundled npm as proto's global default, only if none is pinned. No apt `nodejs` or brew `node`: they'd clash with nvm and per-project versions. `extend.bashrc` puts `~/.proto/shims` and `~/.proto/bin` on `PATH`; setup hooks that need Node (`skills/setup`) add them themselves, since the shell config isn't loaded during the first install (and `proto` sorts before them, so its hook runs first).
- **App shortcuts on GNOME: the Run or raise extension.** Raycast-style per-app keys (Hyper+letter, `switch-back-when-focused`) live in `gnome/run-or-raise.conf`; `gnome/setup` installs the extension from extensions.gnome.org for the running GNOME version and enables it through `org.gnome.shell enabled-extensions` (it only loads after logging out and in on Wayland, so check it by its folder, not `gnome-extensions info`). Not the Ubuntu Dock's or GNOME's switch-to-application shortcuts: they're tied to dock positions, can't switch back, and the dock's open a new window when Ctrl (part of Hyper) is held. No launcher daemons (Vicinae and the like): GNOME's own search launches apps.
- **Hot corners on GNOME: the CHC-E extension** (Custom Hot Corners – Extended), installed and enabled by `gnome/setup` the same way as Run or raise. GNOME's own hot corner only opens the overview from the top-left. Each corner's action lives at its own relocatable settings path (`…/custom-hot-corners-extended/monitor-<n>-<corner>-<trigger>/`), which `gsettings` only reaches with `--schemadir` pointing at the extension's schemas, so the corners are a list in `gnome/setup`, not in `gnome/settings`.
- **Window switcher on GNOME: the AATWS extension** (Advanced Alt-Tab Window Switcher), installed and enabled by `gnome/setup` the same way, to show only the current monitor's windows. GNOME's own can only filter by workspace. Its settings also need `--schemadir`, so they're a list in `gnome/setup` too.
- **Grammar checking on Linux: Eloquent and a shortcut.** LanguageTool has no Linux app that works inside other apps. `eloquent/setup` installs Eloquent (Flathub, `--user`, only in a GNOME session), and `eloquent/eloquent-fix`, on Hyper+G through `gnome/run-or-raise.conf`, sends the selected text to its local server (port 8081, started when needed) and copies the corrected text. Pasting stays manual: doing it from a script on GNOME Wayland needs `ydotool` with access to `/dev/uinput`, which can simulate any input.
- **Terminal multiplexer on Linux: cmux TUI**, matching the cmux app on macOS. `cmux/setup` installs it on Linux with the official installer (default channel, `~/.cmux/bin`), with its bin folder on `PATH` for the run so the installer doesn't edit `~/.bashrc`; `extend.bashrc` adds it. Its keys: `cmux/cmux-tui.json` (strict JSON, no comments, unknown top-level keys void the file) binds Alt chords, and `ghostty/linux.conf` maps the Mac cmux keys (Cmd, which the Corne's Linux mode sends as Ctrl) to them with `esc:`, since cmux TUI won't bind plain Ctrl keys. Keep the two files in step. Workspace and tab names are automatic (`extend.bashrc`, `cmux/cmux-tab-title` and the hooks in `claude/settings.json`); they use emoji because cmux TUI doesn't draw icons or colours. The work folder comes from `WORK_DIRECTORY`, exported in `~/.bashrc.local`: never write its real path here. The settings merge replaces lists whole, so a machine's own hooks for `SessionStart`, `UserPromptSubmit`, `Stop` or `SessionEnd` would be lost.
- **Face unlock at home only: `howdy/howdy-home`, installed by hand.** `howdy/` has no `links`, `packages` or `setup` on purpose, so `./install` skips it: it needs an infrared camera and a Howdy already set up. The script's own `install` command copies it to `/usr/local/sbin`; never link it there, since root runs it and the repo is writable by the user. The home Wi-Fi's UUID lives in `/etc/howdy-home.uuid`, never here.
- **Shell: bash everywhere**, including macOS. `bash/packages` installs Homebrew's `bash` and `bash-completion@2` on macOS; `bash/setup` registers it in `/etc/shells` and makes it the login shell. `bash/extend.bashrc` must still load without errors under `/bin/bash` 3.2 (guard bash 4+ features).
- **License:** [0BSD](LICENSE).

## Hard rules

1. **This repository is public.** Never commit secrets, tokens, API keys, SSH/GPG private keys, passwords, internal hostnames, work-related identifiers or any personal data beyond what's already public (name, GitHub handle). Use placeholders; real values belong in machine-owned files (`~/.bashrc.local`, `~/.gitconfig`). If you spot a secret in a file or diff, stop and flag it.
2. **Never touch the real `$HOME` without explicit permission.** Don't run install/bootstrap scripts, create symlinks or overwrite files outside this repo unless the user asks for it. Test against a temporary `HOME` instead (e.g. `HOME="$(mktemp -d)" ./install --dry-run`). Package installs and setup hooks change the real system even with a temporary `HOME`; test those in a throwaway container with `docker run --rm -v "$PWD:/src:ro" <image> sh /src/test/container.sh` (runs `test/install-twice.sh` as a non-root sudo user, like CI).
3. **Never overwrite existing user files silently.** Install scripts must back up (or skip and warn about) any pre-existing file before replacing it.
4. **Keep it idempotent.** Running any install script twice must produce the same result and no errors.

## Cross-platform conventions

- Everything must work on **both macOS and Linux** unless it lives in an OS-specific location or is guarded by an OS check:

  ```bash
  case "$(uname -s)" in
    Darwin) ... ;;
    Linux)  ... ;;
  esac
  ```

- Mind GNU vs BSD differences (`sed -i`, `readlink -f`, `date`, `stat`, `find`, `grep -P`). Prefer portable flags or detect the variant.
- macOS ships Bash 3.2 at `/bin/bash`. Scripts should either stay compatible with it or explicitly require a newer shell and say so.
- Check that a command exists (`command -v foo >/dev/null 2>&1`) before configuring or calling it; a missing optional tool must not break shell startup.
- Respect XDG paths (`${XDG_CONFIG_HOME:-$HOME/.config}`) where the tool supports them.

## Shell scripts

- Start with a shebang (`#!/usr/bin/env bash` or `#!/bin/sh`) and `set -euo pipefail` for Bash scripts.
- Quote variables, use `"$HOME"` rather than `~` inside scripts, and never hard-code `/Users/<name>` or `/home/<name>`.
- Lint with [ShellCheck](https://www.shellcheck.net/) (`-S warning`) and format with [shfmt](https://github.com/mvdan/sh) (defaults: tabs). CI enforces both.
- Keep shell startup fast: avoid slow commands (network calls, `brew --prefix` in loops, heavy `eval`s) in rc files; cache where possible.

## Config files

- Add a short comment explaining anything non-obvious (why a setting exists, not what it does).
- Machine- or secret-specific values belong in the machine-owned files, never in the repo.
- Don't add configs for tools the user didn't ask for.

## Workflow

- This repo lives in `~/.dotfiles`. Before committing, check `git config user.email` is the personal identity (not a made-up `user@host.local`); never commit with `-q`, which hides git's warning about guessed identities.

- CI (`.github/workflows/ci.yml`) must stay green: it runs `./install` twice on every supported platform and fails on any change in the second run or any error while loading the shell config. When adding output to `install` or a `setup` hook that signals a change, start the line with one of the verbs `test/install-twice.sh` looks for (`link`, `backup`, `install`, `Adding`, `Creating`, `Installing`, `Linking`, `Changing`, `Setting`, `brew install`).

- Keep changes small and focused; one topic per commit.
- Update `README.md` when installation steps, requirements or layout change, and update this file when a convention is decided.
- Before committing, review the diff for secrets and absolute personal paths.
