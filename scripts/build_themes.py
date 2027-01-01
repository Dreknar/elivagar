"""Build every Elivagar theme from the Nine Realms palette into themes/ and check the contrast.

Usage: python3 scripts/build_themes.py [--check]

With --check nothing is written; the exit code is 1 when a file in themes/ is out of date.
"""
import json
import sys

from color_roles import ACCENTS, MINIMUM_CONTRAST, ROOT, VARIANTS, ColorRoles, get_contrast
from editor_themes import build_fresh, build_glow, build_text_mate
from prompt_theme import build_prompt
from syntax_rules import STYLES
from tool_themes import (
    build_atuin,
    build_btop,
    build_delta,
    build_eza,
    build_iterm,
    build_jnv,
    build_lazydocker,
    build_lazygit,
    build_pretty,
    build_ripgrep,
    build_shell,
    build_tlrc,
    build_tmux,
    build_windows_terminal,
    build_yazi,
)

THEMES = ROOT / "themes"
# yazi expands ~ in this path; the link always points at the active variant.
TEXT_MATE_LINK = "~/.local/state/elivagar/theme/syntax.tmTheme"


def to_json(data):
    return json.dumps(data, indent=2, ensure_ascii=False) + "\n"


def build_files():
    files = {}
    variants = [ColorRoles(variant) for variant in VARIANTS]
    for colors in variants:
        files.update({f"{colors.variant}/{name}": content for name, content in {
            "elivagar.omp.json": to_json(build_prompt(colors)),
            "shell.zsh": build_shell(colors),
            "syntax.tmTheme": build_text_mate(colors),
            "eza/theme.yml": build_eza(colors),
            "delta.gitconfig": build_delta(colors),
            "btop.theme": build_btop(colors),
            "lazygit.yml": build_lazygit(colors),
            "lazydocker/config.yml": build_lazydocker(colors),
            "yazi.toml": build_yazi(colors, TEXT_MATE_LINK),
            "atuin.toml": build_atuin(colors),
            "tmux.conf": build_tmux(colors),
            "jnv.toml": build_jnv(colors),
            "tlrc.toml": build_tlrc(colors),
            "ripgreprc": build_ripgrep(colors),
            "pretty.json": to_json(build_pretty(colors)),
            "glow.json": to_json(build_glow(colors)),
            "fresh.json": to_json(build_fresh(colors)),
        }.items()})
    files["iterm2.json"] = to_json(build_iterm(variants))
    files["windows_terminal.json"] = to_json(build_windows_terminal(variants))
    return files


def check_contrast():
    """Return the number of checked text colors; raise when one is hard to read."""
    checked = 0
    for variant in VARIANTS:
        colors = ColorRoles(variant)
        names = [*ACCENTS, "text", "text_muted", "text_subtle", *(style[colors.index] for style in STYLES.values())]
        for name in dict.fromkeys(names):
            contrast = get_contrast(colors[name], colors["background"])
            checked += 1
            if contrast < MINIMUM_CONTRAST:
                raise ValueError(f"{variant}: {name} has a contrast of {contrast:.2f}")
    return checked


def main():
    checked = check_contrast()
    outdated = []
    for name, content in build_files().items():
        path = THEMES / name
        if path.exists() and path.read_text() == content:
            continue
        outdated.append(name)
        if "--check" not in sys.argv:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(content)
    if "--check" in sys.argv and outdated:
        sys.exit(f"Out of date, run python3 scripts/build_themes.py: {', '.join(outdated)}")
    print(f"{len(build_files())} files, {len(outdated)} written, {checked} text colors with at least "
          f"{MINIMUM_CONTRAST}:1 contrast")


if __name__ == "__main__":
    main()
