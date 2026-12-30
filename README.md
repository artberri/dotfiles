# artberri/dotfiles

[![CI](https://github.com/artberri/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/artberri/dotfiles/actions/workflows/ci.yml)

My personal configuration files ([@artberri](https://github.com/artberri)), shared across the machines I use, both **macOS** and **Linux**.

It replaces my previous, now archived, Ansible-based setup: [artberri/devenv](https://github.com/artberri/devenv).

## Goals

- **One source of truth** for shell, editor, terminal and tool configuration.
- **Cross-platform**: the same repo works on macOS and Linux, with OS-specific bits kept clearly separated.
- **Simple to bootstrap**: a fresh machine should be one clone and one command away from feeling like home.
- **Idempotent**: running the install again is always safe and only applies what changed.
- **Safe to publish**: this repo is public, so no secrets, tokens or machine-specific private data live here. Those stay in each machine's own files (`~/.bashrc.local`, `~/.gitconfig`).

## New machine

The whole setup, in order. Steps 1–4 get the files in place; the rest are the machine-specific bits this public repo deliberately doesn't hold.

1. **Prerequisites.**
   - macOS: install the command line tools (`xcode-select --install`, gives you git) and [Homebrew](https://brew.sh).
   - Ubuntu: `sudo apt install git curl`.
2. **SSH key** (for GitHub and servers). Either copy `~/.ssh/id_ed25519` and `id_ed25519.pub` from the old machine (somewhere private: AirDrop, a USB stick) and `chmod 600 ~/.ssh/id_ed25519`, or create a new one with `ssh-keygen -t ed25519` and add the `.pub` to GitHub under *Settings → SSH and GPG keys*. On macOS, store its passphrase in the Keychain once with `ssh-add --apple-use-keychain ~/.ssh/id_ed25519`.
3. **Clone into `~/.dotfiles`** (the git identity below relies on that path):

   ```bash
   git clone git@github.com:artberri/dotfiles.git ~/.dotfiles
   ```

4. **Install**, then open a new terminal (cmux, on macOS):

   ```bash
   ~/.dotfiles/install
   ```

5. **Git identities.** Add `includeIf` blocks to `~/.gitconfig`, one per identity, and one for `~/.dotfiles` itself ([example](#machine-specific-config)). Until a repo has an email, git refuses to commit there (`user.useConfigOnly`) rather than making one up from the hostname.
6. **Commit signing**: import or create the GPG keys and point each identity at its key ([steps](#commit-signing-on-a-new-machine)).
7. **Machine-specific shell config** (work aliases, tool paths…) goes in `~/.bashrc.local`; extra SSH hosts in `~/.ssh/config`.
8. **macOS only:** open Karabiner-Elements once and allow what it asks for (driver, input monitoring), or the remaps won't apply. Log out and in once so all [macOS settings](#macos-settings) apply. If the Mac stays plugged in most of the time, set the charge limit to 80% in System Settings → Battery → ⓘ next to Charging (Ajustes de carga): it can't be set from a script.
9. **Check:** `dot doctor` should say *all good*. It checks links, packages, the repo's sync with GitHub, and that every identity has an email and a usable signing key.

## Installation

Requirements: `git`, and on macOS [Homebrew](https://brew.sh). Linux support targets **Ubuntu** (24.04 and later); other distros get the links and config but must install packages by hand.

```bash
git clone https://github.com/artberri/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./install
```

`install` is a small, dependency-free Bash script that installs the packages the configs rely on (eza, duf, jq, fzf, zoxide, starship, delta, Ghostty…) and symlinks the files in this repo into `$HOME`. Because they are symlinks, editing a config in the repo takes effect immediately. Existing files are moved to `~/.dotfiles-backup/<timestamp>/` (keeping their path relative to `$HOME`) before being replaced, and re-running it is safe.

```bash
./install                # all tools
./install bash           # only some tools
./install --dry-run      # show what would change
./install --no-packages  # skip installing packages
./install --no-setup     # skip setup hooks
```

### Packages

Packages come from **Homebrew** on macOS and **apt** on Ubuntu, and only missing ones are installed, so re-running is quick and doesn't ask for `sudo` when there's nothing to do. Some tools only exist in recent releases' apt repositories:

| Package | Ubuntu |
|---|---|
| jq, duf, bash-completion, eza, git-delta | 24.04+ |
| starship | 25.10+ |
| ghostty | 26.04+ |

Where apt doesn't have it, starship is installed with its [official installer](https://starship.rs) into `~/.local/bin`. eza and delta are skipped with a warning: the shell config falls back to plain `ls`, but git diffs need delta. Ghostty is skipped with a pointer to [its Linux install options](https://ghostty.org/docs/install/binary#linux) (community builds aren't installed automatically); its config is linked anyway and applies once it's installed.

### Ghostty

[Ghostty](https://ghostty.org) is the terminal on Linux, and its config also drives cmux on macOS. `./install ghostty` installs it (Homebrew cask on macOS, apt on Ubuntu 26.04+), links its config and theme into `~/.config/ghostty/`, and installs FiraCode Nerd Font if no installed font provides it (Homebrew cask on macOS, the official [Nerd Fonts](https://www.nerdfonts.com) release into `~/.local/share/fonts` on Linux).

Settings that differ by OS live in `ghostty/macos.conf` and `ghostty/linux.conf`; the one for the current OS is linked as `~/.config/ghostty/os.conf` and loaded last. The font size is one of them: macOS maps points to 72 dpi and Linux to 96, so the same size looks bigger on Linux.

On macOS, `~/Library/Application Support/com.mitchellh.ghostty/config` is loaded after the shared config, so it can hold per-machine overrides.

### cmux

On macOS I use [cmux](https://www.cmux.dev) as my terminal instead of Ghostty. `./install cmux` installs it (Homebrew cask) and links `cmux/cmux.json` to `~/.config/cmux/cmux.json`. Settings in that file override the ones in cmux's Settings window, which stay on the machine. Terminal settings (font, theme, keybinds) come from the Ghostty config above.

To open cmux from anywhere, give it a [Raycast](#raycast-macos) hotkey: Hyper+F.

On Linux, `./install cmux` installs [cmux TUI](https://cmux.com/docs/tui), the terminal version of cmux, and every Ghostty window opens it (a plain login shell when it isn't installed; quit it with Ctrl+B D). It uses the official installer, into `~/.cmux/bin` without sudo, on its default Linux channel (cmux NEXT builds), and leaves `~/.bashrc` alone (`extend.bashrc` adds it to `PATH`); cmux updates itself from there. `cmux/cmux-tui.json` (linked to `~/.config/cmux/cmux-tui.json`) adds an Alt shortcut to each action, and `ghostty/linux.conf` makes the Mac cmux keys send them: the Corne's Linux mode turns Cmd into Ctrl, and cmux TUI doesn't bind plain Ctrl keys. So Ctrl+T new tab, Ctrl+W close tab, Ctrl+N new workspace, Ctrl+D and Ctrl+Shift+D split right and down, Ctrl+U/O previous and next tab, Ctrl+I/K previous and next workspace. In Ghostty those keys no longer reach the shell (Ctrl+W, Ctrl+U and Ctrl+K stop editing the line, Ctrl+D stops closing it). cmux TUI's own Ctrl+B prefix keys still work.

cmux TUI also names things by itself, leaving names set by hand alone:

- **Workspaces** after the project folder, when a shell enters it: 💼 for projects in `WORK_DIRECTORY`, 🏠 for `~/Pets` and `~/.dotfiles`. `WORK_DIRECTORY` is private to each machine: add `export WORK_DIRECTORY="$HOME/work"` to `~/.bashrc.local`. Without it, only personal projects are named.
- **Tabs** after the running command or the Claude Code session, through `cmux/cmux-tab-title` (the hooks are in `claude/settings.json`). A Claude tab also gets 💼 or 🏠 when its account doesn't match the folder.

### Raycast (macOS)

[Raycast](https://www.raycast.com) opens apps with hotkeys; `./install raycast` installs it (Homebrew cask). Its own hotkey is Hyper+P (the Corne's outer right thumb key): set it in Settings → General → Raycast Hotkey, and leave Raycast's Hyper Key option off, since the Corne already sends a real Hyper. To open or switch to cmux, give it a hotkey: Hyper+F. Raycast keeps app hotkeys in its own settings, not in this repo, so set it again on each new Mac: open Raycast, type `cmux`, press ⌘K, choose Configure Command, then Hotkey (Hyper is Ctrl+Opt+Cmd+Shift, shown as ✦).

Karabiner's own Hyper+letter app shortcuts are in `karabiner/config/assets/complex_modifications/artberri.json`.

### AltTab (macOS)

[AltTab](https://alt-tab.app) switches between windows, like Alt+Tab on Linux and Windows; `./install alttab` installs it (Homebrew cask). It keeps its settings on the machine, so on each new Mac set its shortcut to Hyper+Space (hold the Corne's middle left thumb key and press Space). GNOME uses the same key for its window switcher (see [GNOME settings](#gnome-settings-linux)).

### Editor defaults

`~/.editorconfig` gives every editor the same defaults for files under `$HOME`: UTF-8, LF, a final newline, no trailing whitespace and **tabs** (spaces for YAML, where tabs aren't allowed). A project's own `.editorconfig` always wins. Projects without one get these settings, and so does Prettier, which reads `.editorconfig` when the project has no Prettier config of its own.

### bat

`bat` (a `cat` with syntax highlighting) uses the terminal's colours, so it follows the Ghostty theme. It also highlights `man` pages and powers the file preview in fzf's Ctrl-T.

### Karabiner (macOS)

[Karabiner-Elements](https://karabiner-elements.pqrs.org) key remaps: terminal-style Ctrl shortcuts on Cmd in Ghostty, Home/End to line start/end, Cmd+arrows to move by word, Hyper (Ctrl+Opt+Cmd+Shift) + letter to open apps, and per-keyboard modifier swaps. The whole `~/.config/karabiner` folder is linked (Karabiner replaces `karabiner.json` when saving, which would break a file link), so changes made in Karabiner's settings show up here as uncommitted changes. Its automatic backups are git-ignored.

The built-in keyboard's remaps (Caps Lock → Backspace, right Cmd → Enter, fn → Cmd → Option → Ctrl → fn) are a rule that matches any built-in keyboard (`is_built_in_keyboard`), so they work on every Mac as is. External keyboards' remaps are keyed by vendor and product ID in Karabiner's Devices settings.

### macOS settings

`macos/defaults` lists the system settings every Mac gets: fast key repeat (no accent picker on hold), no auto-correct or smart quotes and dashes, dark mode without natural scrolling, tap to click, an auto-hiding Dock, hot corners like on GNOME (top-left Mission Control, top-right the current app's windows, bottom-right the desktop), Finder with path bar and file extensions, no `.DS_Store` files on network or USB drives, PNG screenshots without window shadows in `~/Screenshots`, and Print Screen (F13, the Corne's outer left thumb key) opening the screenshot toolbar, like ⌘⇧5. It also turns on Touch ID for `sudo` by adding `pam_tid.so` to `/etc/pam.d/sudo_local` (macOS 14+, survives OS updates; asks for your password once). Where Touch ID isn't available, such as over SSH or inside tmux, `sudo` asks for the password as before. `./install` writes only the ones that differ and restarts the Dock or Finder only when theirs changed. Key repeat, appearance and the trackpad fully apply after logging out and in.

To change a setting, edit `macos/defaults` (not System Settings, or the next `./install` puts it back).

### GNOME settings (Linux)

`gnome/settings` lists the GNOME settings every Ubuntu desktop gets: middle-click paste (off by default since Ubuntu 26.04), dark mode with a purple accent and the matching Yaru themes, the Ubuntu Dock at the bottom, auto-hiding, only as wide as its icons, with large icons, Show Apps on Hyper+P as well as Super+A (the key that opens Raycast on macOS), the window switcher on Hyper+Space as well as Alt+Tab (AltTab's key on macOS), full screen for any window on Hyper+Enter, and Super+Left/Right moving the window to the monitor on that side (tiling to half the screen stays on Super+4/6 on the numeric keypad). `./install` applies them with `gsettings`, writing only the ones that differ, and only when run inside a GNOME session (not over SSH or in a container). A key that doesn't exist on the machine, such as the Dock's without the Ubuntu Dock, is skipped with a warning.

To change a setting, edit `gnome/settings`, or find a setting you changed in Settings with `dconf dump /` and add it there.

**File previews:** `gnome/packages` installs [GNOME Sushi](https://gitlab.gnome.org/GNOME/sushi), so Space previews the selected file in Files, like Quick Look in the macOS Finder.

**App shortcuts:** the [Run or raise](https://github.com/CZ-NIC/run-or-raise) extension gives apps their own key, like Raycast's hotkeys on macOS: Hyper+F opens Ghostty or switches to it, and pressed again in Ghostty goes back to the previous app. `./install gnome` installs it from extensions.gnome.org (the release for the running GNOME; not in apt), turns it on, and links its shortcuts from `gnome/run-or-raise.conf` to `~/.config/run-or-raise/shortcuts.conf`. GNOME loads a newly installed extension only after logging out and back in. After editing the shortcuts, turn the extension off and on (`gnome-extensions disable run-or-raise@edvard.cz`, then `enable`) to reload them.

**Hot corners:** the [CHC-E](https://github.com/G-dH/custom-hot-corners-extended) extension sets them up like on macOS: top-left shows all windows, top-right the current app's windows, bottom-right the desktop, on the built-in display. `./install gnome` installs it the same way as Run or raise and sets the three corners; change them in the list in `gnome/setup` (action names are in the extension's `src/prefs/actionList.js`), or try others in its preferences first.

**Window switcher:** the [AATWS](https://github.com/G-dH/advanced-alttab-window-switcher) extension makes Alt+Tab and Hyper+Space show only the windows on the monitor with the focused window. `./install gnome` installs it the same way and sets both options; change them in the list in `gnome/setup`.

### Grammar checking (Linux)

Hyper+G corrects the selected text in most apps, Slack included: select it (Ctrl+A for a whole message), press Hyper+G, read the notification listing the changes, and paste with Ctrl+V over the selection. If an app doesn't share its selection, press Ctrl+C first and click an empty spot so nothing is selected.

`./install eloquent` installs [Eloquent](https://github.com/sonnyp/Eloquent) from Flathub and links the script behind the key, `eloquent/eloquent-fix`. The text goes only to Eloquent's own LanguageTool server on this machine; the script starts it when it isn't running, so the first use takes a few seconds. It applies LanguageTool's first suggestion for each mistake, which isn't always the right one, and leaves style suggestions, @mentions, #channels, :emoji: codes, links and `code` alone. The language is detected from the text (British English for English). The key itself is in `gnome/run-or-raise.conf`, so it needs `./install gnome` too.

### Face unlock at home only (Ubuntu)

`howdy/howdy-home` keeps [Howdy](https://github.com/boltgolt/howdy) face unlock on only while the laptop is on its home Wi-Fi, and off anywhere else, during sleep and at startup until that Wi-Fi connects. It covers everything Howdy does, `sudo` included; the password always works.

`./install` doesn't set it up: it's only for laptops with an infrared camera. With Howdy installed and a face enrolled, run it once while connected to the home Wi-Fi (it must use WPA):

```bash
sudo ~/.dotfiles/howdy/howdy-home install
howdy-home status           # at home? face unlock on?
sudo howdy-home uninstall   # remove it, leaving face unlock as it is
```

It copies itself to `/usr/local/sbin` and adds a NetworkManager hook and a systemd service. It's a copy, not a link, because it runs as root: run `install` again after editing it. The Wi-Fi's ID stays on the machine, in `/etc/howdy-home.uuid`.

After waking at home, wait on the clock screen until the Wi-Fi is back before pressing a key: Howdy only looks for a face when the password prompt opens.

### Claude Code

`claude/` keeps [Claude Code](https://code.claude.com) the same on every machine, without publishing anything private:

- **Two accounts:** `cc` starts Claude Code with the default config folder, `~/.claude` (e.g. a work account). `ccc` starts it with `~/.claude-personal` (through `CLAUDE_CONFIG_DIR`), a separate login with its own settings, history and plugins. `./install` creates `~/.claude-personal`; run `ccc` once and `/login` with the personal account. Both get everything below.
- **Linked:** `CLAUDE.md` (personal standing instructions for every project), `keybindings.json`, the `/history` command and the `typescript7-lsp` plugin, which runs TypeScript 7's own language server in place of the official `typescript-lsp` (it can't start with TypeScript 7, so `claude/settings.json` turns it off; see [its README](claude/plugins/typescript7-lsp/README.md)).
- **Merged:** each folder's `settings.json` stays the machine's file (it holds `env` values and work plugins, and `/config` and `/model` rewrite it). `./install` merges only the shared preferences from `claude/settings.json` into it (full-screen mode, voice with hold-to-talk on Space, the LSP tool, which official plugins are on, the hooks that name cmux tabs), key by key, and only when something differs.
- **Personal only:** `~/.claude-personal` also gets `claude/settings.personal.json`, the preferences for my own skills and plugins that a work account in `~/.claude` shouldn't get: the switches for the git guardrails and the OCR review offer, the auto-mode rule that lets the pinned OCR review CLI run, the `clangd-lsp` plugin, and sideline's pane background (the Ghostty theme's, under `sideline@inline`, the id of a plugin loaded from a folder). `ccc` also loads my own plugins from their checkouts in `~/Pets/sideline/plugin` and `~/Pets/skills` (`CLAUDE_CODE_PLUGIN_DIRS`). Lists such as the auto-mode rules are replaced whole when merged, so a machine's own rules belong in the shared files or nowhere.
- **Never in the repo:** `.claude.json`, history, transcripts and anything else in those folders.

**No co-author lines in personal repos.** Claude adds `Co-Authored-By: Claude` to commits and a "Generated with Claude Code" line to PRs by default. It's switched off:

- for this repo, by its committed `.claude/settings.json`, which works however Claude is started;
- for every repo under the folders in `CLAUDE_NO_ATTRIBUTION_DIRS` (colon-separated; `~/Pets` and `~/.dotfiles` by default, change it in `~/.bashrc.local`), by a `claude` shell function that adds the setting when started from a terminal inside them. Repos elsewhere keep the default.

For a single repo, add `{"attribution": {"commit": "", "pr": ""}}` to its `.claude/settings.local.json` (git-ignored globally).

### Agent skills

`skills/list` names the third-party skills to have on every machine, one `source skill` pair per line (the source is a GitHub `owner/repo`). `./install skills` installs the missing ones for Claude Code in both config folders with the [skills CLI](https://skills.sh), pinned in `skills/setup` and run through `npx`. It uses proto's Node (see below): without it the step is skipped with a warning, so run `dot install proto skills`. To update them, run `npx skills update -g`.

To add a skill, add its line to `skills/list` and run `dot install skills`. To remove one, delete its line and its folder from `~/.claude/skills/` and `~/.claude-personal/skills/`.

### Node.js (proto)

Node comes from [proto](https://moonrepo.dev/proto), never from apt or Homebrew, so no system-wide Node gets in the way of nvm or of a project's own version. `./install proto` installs proto (Homebrew on macOS, its official installer into `~/.proto` on Linux, without touching `~/.bashrc`) and, unless a default is already set, makes the current Node LTS and its bundled npm proto's global default in `~/.proto/.prototools`. That default only applies where no project pins a version: proto reads `.prototools`, `.nvmrc` and `.node-version`, and while `nvm use` is active, nvm's Node comes first on `PATH`. `extend.bashrc` puts proto's shims and binaries on `PATH`.

The default is an exact version, so it doesn't change by itself. To move it to a newer LTS, run `proto install node lts` and `proto pin node lts --resolve --to global`.

### Bash everywhere

Bash is the shell on every machine, macOS included. `./install bash` links the shared config to `~/.extend.bashrc` and adds a line to `~/.bashrc` that loads it. On macOS it also makes Homebrew's up-to-date bash your login shell (the system `/bin/bash` is stuck at 3.2) and adds it to `/etc/shells`. It asks for your password for `sudo` and `chsh`.

## Layout

One folder per tool. Each folder has a `links` file listing what to symlink where and/or a `packages` file listing what it needs installed, plus optionally a `setup` script for anything else (changing the shell…). Tools without config, like `gh` or `ripgrep`, live in `cli/`, which only has `packages`.

```text
bash/
  links          # "<source> <target relative to $HOME> [macos|linux]" per line
  packages       # optional: "<brew name> [apt=<name>|apt=-] [cmd=<command>]" per line
  extend.bashrc
  setup          # optional
git/
  ...
install
```

## Testing

CI runs on every push and weekly: ShellCheck and shfmt, then `./install` **twice** on Ubuntu 24.04/26.04 and macOS. It fails if the second run changes anything or if the shell config prints errors in any bash on the system (including macOS's `/bin/bash` 3.2).

To run a Linux check locally (it changes the container, never your machine):

```bash
docker run --rm -v "$PWD:/src:ro" ubuntu:24.04 sh /src/test/container.sh
```

## Updating

`./install` links a `dot` command into `~/.local/bin` (on PATH), so from anywhere:

```bash
dot update          # git pull, then ./install
dot doctor          # is this machine in sync with the repo? (links, packages, git identities and signing keys, unpushed or missing commits)
dot install [args]  # ./install with any of its options
dot unlink [tool…]  # remove the links and restore the latest backups (packages stay installed)
dot dir             # print the repo path, e.g. cd "$(dot dir)"
```

## Machine-specific config

Some files belong to each machine and are **never** symlinked: `~/.bashrc`, `~/.bash_profile`, `~/.gitconfig` and `~/.ssh/config`. Tool installers (nvm, bun, gcloud, `gh auth setup-git`…) love to append to them, and those changes shouldn't end up as noise in this repo. Anything personal, secret or specific to one machine goes there too.

The shared config is loaded alongside them instead:

| Shared (this repo) | Machine-owned | How it's loaded |
|---|---|---|
| `~/.extend.bashrc` | `~/.bashrc` | `./install bash` appends a line to `~/.bashrc` that sources it |
| `~/.config/git/config` | `~/.gitconfig` | Git reads both; `~/.gitconfig` wins |
| `~/.ssh/dotfiles.conf` | `~/.ssh/config` | `./install ssh` appends an `Include` at the end; host entries above it win. Hosts never go in this repo |
| `~/.inputrc` | `~/.inputrc.local` | `~/.inputrc` includes it last |

Your own hand-written, machine-specific shell config (aliases, work shortcuts, completions) goes in **`~/.bashrc.local`**. `~/.extend.bashrc` loads it at the end, so it can override anything shared. `./install bash` creates it empty if it's missing. It is never committed, and unlike `~/.bashrc` no installer writes to it.

For example, a `~/.gitconfig` that sets a different identity per directory:

```gitconfig
[includeIf "gitdir:~/work/"]
	path = ~/.gitconfig.work
[includeIf "gitdir:~/personal/"]
	path = ~/.gitconfig.personal
# This repo too, or its commits get an address git makes up from the
# hostname (user@host.local), which ends up public on GitHub.
[includeIf "gitdir:~/.dotfiles/"]
	path = ~/.gitconfig.personal
```

### Commit signing on a new machine

Commits are signed with GPG, one key per identity. Signing is switched on in each identity file, not in the shared config, so a machine (or folder) without keys still commits normally.

1. **Get the keys onto the machine.** Find a key's ID with `gpg --list-secret-keys --keyid-format long` (the part after `ed25519/` or `rsa4096/`).
   - *Reuse an existing key*: on the old machine run `gpg --export-secret-keys --armor <KEY_ID> > key.asc`, move the file over something private (AirDrop, a USB stick; not email or a synced folder), then on the new one run `gpg --import key.asc`, mark it as yours with `gpg --edit-key <KEY_ID>` → `trust` → `5` → `quit`, and delete `key.asc` on both.
   - *Or create a new one*: `gpg --full-generate-key` (ECC/ed25519, the email of that identity), then add `gpg --armor --export <KEY_ID>` to GitHub under *Settings → SSH and GPG keys → New GPG key*. The email must be a verified email of that GitHub account, or GitHub shows the commit as *Unverified*.
2. **Run `./install`.** It installs GnuPG and, on macOS, `pinentry-mac`, a passphrase dialog that also works for commits made from editors.
3. **Point each identity at its key** in its identity file (e.g. `~/.gitconfig.personal`):

   ```gitconfig
   [user]
   	email = you@example.com
   	signingkey = <KEY_ID>
   [commit]
   	gpgsign = true
   ```

4. **Check it** in a repo of that identity (this one, for the personal identity):

   ```bash
   git commit --allow-empty -m "Test signing"   # asks for the passphrase
   git log --show-signature -1                  # should say "Good signature"
   git reset --soft HEAD~1                      # drop the test commit
   ```

   On macOS, tick *Save in Keychain* in the passphrase dialog so it doesn't ask again.

Key IDs, emails and identity files never go in this repo.

## Inspiration and resources

- [dotfiles.github.io](https://dotfiles.github.io/) and its [inspiration](https://dotfiles.github.io/inspiration/) list
- [webpro/awesome-dotfiles](https://github.com/webpro/awesome-dotfiles)
- [artberri/devenv](https://github.com/artberri/devenv), my previous setup

## License

[0BSD](LICENSE). Take anything you find useful, no attribution required.
