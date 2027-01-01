<picture>
  <source media="(prefers-color-scheme: light)" srcset="assets/logo_light.svg">
  <img src="assets/logo_dark.svg" alt="Elivagar" width="420">
</picture>

Dotfiles for macOS and Linux: a fast zsh, a calm prompt and a set of terminal tools, all in the colors of Nine Realms.

In Norse mythology Élivágar are the rivers that flowed at the beginning of the world. The prompt follows the logo: three streams (path, git, environment) in blocks with round ends, and a golden spark, where you type.

<picture>
  <source media="(prefers-color-scheme: light)" srcset="images/terminal_light.png">
  <img src="images/terminal_dark.png" alt="A terminal with a file list, highlighted Python code and the Elivagar prompt" width="900">
</picture>

For an interactive tour, download the repository and open `presentation/index.html` in a browser.

## Install

```sh
git clone https://github.com/Dreknar/elivagar ~/elivagar
cd ~/elivagar
./install.sh --dry-run   # shows every step and changes nothing
./install.sh
```

Open a new terminal, choose the font **Maple Mono NF** in its settings and run `elivagar doctor`.

The installer adds Homebrew when it is missing, installs the packages of the [Brewfile](Brewfile), the font, Python and the zsh plugins, and links the configuration. It is safe to run again. Keep the directory after the installation: your configuration files are links into it.

| Option | Effect |
| --- | --- |
| `--dry-run` | Shows every step and changes nothing |
| `--no-packages` | Only links, themes and zsh plugins |
| `--uninstall` | Removes the links and restores the files that were there before |

**Existing files** are renamed to `<name>.bak`. Your git name, email, signing and credential settings move from `~/.gitconfig` to `~/.config/git/config.local`, and your zsh history is copied.

**iTerm2** gets a profile named Elivagar that follows the system appearance. For **Windows Terminal**, see [Windows Terminal over SSH](#windows-terminal-over-ssh). In another terminal, use its own color settings: `gh`, `dive` and parts of `duckdb` use the 16 colors of the terminal.

## Windows

`install.ps1` sets up only the prompt and the colors: oh-my-posh, the font Maple Mono NF, the prompt in Windows PowerShell and PowerShell 7, and the colors of Windows Terminal. The other tools stay on macOS and Linux. Run this in PowerShell; administrator rights are not needed:

```powershell
$script = [scriptblock]::Create((Invoke-RestMethod https://raw.githubusercontent.com/Dreknar/elivagar/main/install.ps1))
& $script -DryRun   # shows every step and changes nothing
& $script
```

In a copy of the repository, run `powershell -ExecutionPolicy Bypass -File install.ps1`. Close Windows Terminal afterwards and open it again.

| Option | Effect |
| --- | --- |
| `-Variant auto` | Follows the dark or light mode of Windows, the default; `dark` and `light` keep one variant |
| `-NoFont` | Leaves the font as it is; the prompt needs a [Nerd Font](https://www.nerdfonts.com) |
| `-DryRun` | Shows every step and changes nothing |
| `-Uninstall` | Brings back the previous settings; oh-my-posh stays until `winget uninstall JanDeDobbeleer.OhMyPosh` |

- The script needs winget, which is a part of Windows 11 and of current Windows 10.
- In `settings.json` it changes only the color scheme and the font in `defaults`, and with `auto` also `theme`. Comments stay, and a copy is next to the file as `settings.json.elivagar.bak`.
- A profile with its own color scheme keeps it.
- Windows PowerShell blocks profiles at first, so the script allows local scripts for your user (execution policy `RemoteSigned`). `-Uninstall` does not change that back.

### Windows Terminal over SSH

The colors apply to SSH connections too, and the other computer uses its own Elivagar.

Keep `elivagar auto` on the remote computer: a new shell asks the terminal for its background and picks the matching variant. This needs Windows Terminal 1.22 or later; an older version gets the dark variant. After a change of the scheme, run `elivagar auto` in shells that are already open. `elivagar dark` and `elivagar light` change only the tools, not the background of the window.

Windows Terminal lists the hosts of `%USERPROFILE%\.ssh\config` as profiles, so each server can have an entry in the menu.

## The `elivagar` command

| Command | Effect |
| --- | --- |
| `elivagar dark`, `light` | Switches every tool to one variant |
| `elivagar auto` | Follows the system appearance (macOS, GNOME) or the background of the terminal (SSH, other desktops); checked when a shell starts |
| `elivagar update` | Updates the packages, Python 3.14.x and the zsh plugins |
| `elivagar doctor` | Checks links, tools, font and Python; `--all` lists every check |
| `elivagar` | Shows the active theme and Python, and the commands |
| `elivagar python managed`, `system`, `status` | Chooses the Python of the terminal |

<picture>
  <source media="(prefers-color-scheme: light)" srcset="images/doctor_light.png">
  <img src="images/doctor_dark.png" alt="elivagar doctor: one line with a check mark for each group, and a summary that names one missing tool" width="900">
</picture>

Shells that are already open keep their colors until you run the command in them or start them again.

## Prompt

Every part is a block in its own color, and it appears only when it has something to say.

| Part | Shown |
| --- | --- |
| `name@host` | Only over SSH |
| Path | Always; starts with an icon of the folder, shortened from the root of the repository |
| Branch, `↑` ahead, `↓` behind | In a git repository |
| `+` staged, `~` modified, `?` untracked, `!` conflicts | When there are any; the block turns red with a conflict |
| Python version and environment | In a Python project or an active environment |
| Docker context | When it is not the default one |
| Duration | For commands that take longer than 2 seconds |
| Exit code | After an error, in a red block |
| `❯` | Always; gold, and red after an error |

The icon shows the kind of the folder: a repository, scripts, source code, documents, pictures, videos, music, downloads, desktop, data, tests, settings, keys and archives. A subfolder keeps the icon of the nearest known folder above it. The names are in `FOLDER_ICONS` of `scripts/prompt_theme.py`; add your own there and build the themes again.

After Enter an old prompt shrinks to `❯`, so the scrollback stays short.

The theme uses two new features of oh-my-posh. `native_status` reads the git status without starting git: the median time for the prompt in a repository with 10,000 files went from 98 ms to 25 ms on Linux. `streaming` shows the prompt after 100 ms at the latest and fills in slow parts later. To turn one off, change it in `scripts/prompt_theme.py` and build the themes again.

## Tools

| Area | Tools |
| --- | --- |
| Shell | [oh-my-posh](https://ohmyposh.dev), [zimfw](https://zimfw.sh), [atuin](https://atuin.sh), [fzf](https://github.com/junegunn/fzf), [zoxide](https://github.com/ajeetdsouza/zoxide), [tmux](https://github.com/tmux/tmux) |
| Files | [eza](https://eza.rocks), [bat](https://github.com/sharkdp/bat), [fd](https://github.com/sharkdp/fd), [ripgrep](https://github.com/BurntSushi/ripgrep), [yazi](https://yazi-rs.github.io), [Fresh](https://github.com/sinelaw/fresh), [glow](https://github.com/charmbracelet/glow) |
| Git | git, [delta](https://github.com/dandavison/delta), [lazygit](https://github.com/jesseduffield/lazygit), [gh](https://cli.github.com), [betterleaks](https://github.com/betterleaks/betterleaks) |
| Data | [duckdb](https://duckdb.org), [harlequin](https://harlequin.sh), [csvlens](https://github.com/YS-L/csvlens), [jnv](https://github.com/ynqa/jnv), jq, yq, [xh](https://github.com/ducaale/xh) |
| Python | [uv](https://docs.astral.sh/uv/), [ruff](https://docs.astral.sh/ruff/), [ty](https://docs.astral.sh/ty/), direnv, just |
| Linters | shellcheck, shfmt, [sqlfluff](https://sqlfluff.com), hadolint, yamlfmt, markdownlint-cli2 |
| Docker | [lazydocker](https://github.com/jesseduffield/lazydocker), [dive](https://github.com/wagoodman/dive) |
| System | btop, dust, duf, doggo, hyperfine, [tlrc](https://github.com/tldr-pages/tlrc) (`tldr`) |

### Keys

| Key | Effect |
| --- | --- |
| `Ctrl-R` | Search the history with atuin; the data stays on this machine |
| `↑` | Earlier commands that contain the typed text |
| `Ctrl-T` | Find a file, with a preview |
| `Alt-C` | Go to a directory, with a preview of its tree |
| `Tab` | Completion in fzf; `<` and `>` switch groups |

### Commands

| Command | Effect |
| --- | --- |
| `ls`, `ll`, `la`, `lt` | eza: short, long with git status, with hidden files, tree |
| `cat` | bat without a pager |
| `z <name>` | Jump to a directory you use often |
| `y` | yazi; the shell stays in the directory where you leave it |
| `csv <file>`, `json <file>` | Browse a table; explore JSON with live jq filters |
| `sql <file> [query]` | Open a CSV, JSON or Parquet file in duckdb as the table `data` |
| `pretty [file]...` | JSON, CSV, XML, tables of commands and more in a readable form |
| `lint <file>...` | Check each file with the linter for its type |
| `leaks` | Look for passwords and tokens in the staged changes |
| `lg`, `lzd` | lazygit, lazydocker |
| `dc`, `dps` | `docker compose`, short `docker ps` |
| `ta` | Open the tmux session `main`, or create it |

### Pretty output

<picture>
  <source media="(prefers-color-scheme: light)" srcset="images/pretty_light.png">
  <img src="images/pretty_dark.png" alt="docker ps and df as tables with borders and colored states, and a JSON file with indentation" width="900">
</picture>

`pretty` finds out what a text is and shows it in a readable form. It reads files and the output of commands:

```sh
pretty data.json
curl -s https://api.github.com/repos/Dreknar/elivagar | pretty
kubectl get pods | pretty
```

| Text | Form |
| --- | --- |
| JSON, JSON lines, XML | Indented and highlighted; numbers and keys stay as they are |
| CSV, TSV, tables of commands | Borders, numbers on the right, colors for states and percentages |
| `KEY=value` lines | Two sorted columns |
| Markdown, diffs, code | glow, delta, bat |

`df`, `ps`, `free`, `env` and the lists of `docker` do this on their own, but only in a terminal: pipes, files and scripts get the original output. Long cells end with `…`. `command ps` shows the original once, `ps ww` whole command lines, and `ELIVAGAR_PRETTY=0` in `~/.config/elivagar/local.zsh` turns it off for good.

`$EDITOR` is Fresh, also for commit messages and in lazygit.

tmux starts only when you ask for it. To keep a session alive when an SSH connection drops, run tmux on the server.

<picture>
  <source media="(prefers-color-scheme: light)" srcset="images/lazygit_light.png">
  <img src="images/lazygit_dark.png" alt="lazygit with the Elivagar colors and diffs drawn by delta" width="900">
</picture>

### Git aliases

| Area | Aliases |
| --- | --- |
| Status | `gs` status, `gd` diff, `gds` diff of staged changes |
| Stage | `ga` add, `gaa` add all, `gap` add by parts, `grs` restore, `grss` unstage |
| Commit | `gc` commit, `gcm` with message, `gca` amend, `gcan` amend and keep the message, `gcf` fixup |
| Branch | `gb` list, `gba` list all, `gbd` delete, `gsw` switch, `gswc` create, `gco` checkout |
| History | `gl` graph, `gla` graph of all branches, `gls` with statistics, `gsh` show |
| Remote | `gcl` clone, `gf` fetch, `gpl` pull, `gp` push, `gpf` force with lease |
| Merge | `gm` merge, `gma` abort, `grb` rebase, `grbi` interactive, `grbc` continue, `grba` abort, `gcp` cherry-pick |
| Stash | `gst` stash, `gstp` pop, `gstl` list |

## Python

uv installs Python 3.14 beside the Python of the system, which is never changed. `python` and `python3` mean the new version only in your terminal; system scripts keep using `/usr/bin/python3`.

- The version is pinned in `config/uv/.python-version`. `elivagar update` installs only patches of that version.
- A `.python-version` file in a project wins when you use uv there.
- Libraries belong in the environment of a project (`uv venv`, `uv add`), so `pip install` outside of one is refused.
- sqlfluff and harlequin run on this Python in environments of their own.
- `elivagar python system` returns to the Python of the system, `elivagar python managed` switches back.

## Your own settings

These files stay outside the repository:

| File | For |
| --- | --- |
| `~/.config/elivagar/local.zsh` | PATH entries, tokens and aliases of this machine; loaded last |
| `~/.config/git/config.local` | Git identity and signing; wins over the shared settings |

Set your identity when there was no `~/.gitconfig` to take it from:

```sh
git config --file ~/.config/git/config.local user.name "Your Name"
git config --file ~/.config/git/config.local user.email "you@example.com"
```

## Repository

| Path | Content |
| --- | --- |
| `bin/elivagar`, `bin/pretty` | The commands |
| `config/` | Configuration, one directory for each tool |
| `config/zsh/modules/` | Own zsh modules |
| `presentation/` | Interactive HTML presentation, works offline |
| `palette/` | The Nine Realms palette |
| `scripts/` | Builds the themes and checks their contrast |
| `themes/` | Built themes, `dark` and `light`; do not edit them by hand |
| `install.sh`, `install.ps1` | Installers for macOS and Linux, and for Windows |
| `tests/` | Checks for the scripts and the installer |

After a change of the palette or a script, run `python3 scripts/build_themes.py`. `tests/run_checks.sh` tests an installation and its removal in a temporary home directory; GitHub runs it on Ubuntu and macOS, and `tests/run_powershell_checks.ps1` in Windows PowerShell and PowerShell 7.

## License

[MIT](LICENSE). The presentation contains the font [Maple Mono](https://github.com/subframe7536/maple-font) under the [SIL Open Font License](presentation/fonts/LICENSE.txt) and [Lucide](https://lucide.dev) icons under the [ISC License](presentation/lucide_license.txt).
