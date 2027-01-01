# Changelog

Versions follow [Semantic Versioning](https://semver.org).

## 1.3.0 - Unreleased

- New command `pretty`: JSON and XML with indentation, CSV and the tables of commands with borders, aligned variables, Markdown, diffs and highlighted files. `command | pretty` and `pretty <file>`.
- `df`, `ps`, `free`, `env` and the lists of `docker` go through `pretty` in a terminal. Pipes and scripts get the original output. `ELIVAGAR_PRETTY=0` turns this off.
- `df` and `free` show sizes in readable units.
- `install.sh`, `install.ps1` and `elivagar` have a new look: a header, numbered steps, check marks and a summary with the next commands.
- `elivagar doctor` shows one line for each group and only the problems in detail; `--all` lists every check.
- `elivagar` without arguments shows the active theme and Python, and the commands.
- The messages are readable on a light background and have no colors with `NO_COLOR` or in a file.
- `lint` marks each file with ✓ or ✗.

## 1.2.1 - Unreleased

- `install.sh` and `elivagar update` replace zsh modules that an older setup downloaded without git. zimfw refused them with "Module was not installed using git".

## 1.2.0 - 2026-12-28

- `install.ps1` sets up only the prompt and the colors on Windows: oh-my-posh, the font, the PowerShell profiles and Windows Terminal. It has `-DryRun` and `-Uninstall`.
- The path in the prompt starts with an icon of the folder: repository, scripts, documents, pictures, downloads and others.

## 1.1.0 - 2026-12-27

- Colors of Nine Realms 1.1.0 in every theme, the logo and the prompt: lighter and less saturated.
- The dark variant sits on near-black navy, `#0d141d`, instead of pure black.
- Line numbers, command suggestions and frames are easier to see.
- New hues: settings files in amber, archives in brown, true and false in heather, built-in functions in blue violet.
- The install command has the real address of the repository.
- The scripts are executable again after `git clone`.
- For Windows Terminal, copy `themes/windows_terminal.json` to Windows again.

## 1.0.0 - 2026-12-25

- Independent repository for macOS and Linux.
- Colors of Nine Realms, dark and light, for the logo, the prompt and the tools. The themes are part of the repository.
- Color schemes for Windows Terminal. `elivagar auto` finds out the background of the terminal over SSH.
- New oh-my-posh theme on two lines, with a colored block for each segment (`diamond` style).
- `elivagar` command: variants, updates, checks and the choice of Python.
- Python 3.14 from uv beside the Python of the system.
- New tools: atuin, betterleaks, csvlens, dive, duckdb, Fresh, glow, hadolint, harlequin, jnv, ruff, sqlfluff, tmux, ty, xh, yamlfmt, yazi.
- eza replaces lsd. To remove lsd, run `brew uninstall lsd`.
- The installer has `--dry-run` and `--uninstall`, keeps the git identity and the shell history, and installs the font on Linux.
- oh-my-posh comes from homebrew-core instead of its own tap.
- Interactive HTML presentation.
