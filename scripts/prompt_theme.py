"""The Elivagar prompt for oh my posh.

The layout follows the logo: three streams (path, git, environment) and a golden spark (prompt sign).
Every segment is a block with round ends. Its text has the color of the terminal background, so the
contrast that build_themes.py checks for text on the background also holds inside the blocks.
"""

STREAMING_TIMEOUT_MS = 100
SLOW_COMMAND_MS = 2000
PATH_WIDTH = 48
PROMPT_COLORS = (
    "path", "git", "environment", "prompt", "changes",
    "container", "remote", "duration", "error", "muted",
)

BLOCK_START = "\ue0b6"
BLOCK_END = "\ue0b4"

# The git segment draws two blocks: the branch, and the changes when there are any. A segment of its
# own for the changes would stay empty when streaming fills in a slow git status later.
GIT_END = f"<p:git,transparent>{BLOCK_END} </>"
GIT_TEMPLATE = (
    "\ue725 {{ .HEAD }}"
    "{{ if gt .Ahead 0 }} ↑{{ .Ahead }}{{ end }}"
    "{{ if gt .Behind 0 }} ↓{{ .Behind }}{{ end }}"
    f"{GIT_END}"
    "{{ $staged := add .Staging.Added .Staging.Modified .Staging.Deleted }}"
    "{{ $modified := add .Working.Modified .Working.Deleted }}"
    "{{ $parts := list }}"
    '{{ if gt $staged 0 }}{{ $parts = append $parts (printf "+%d" $staged) }}{{ end }}'
    '{{ if gt $modified 0 }}{{ $parts = append $parts (printf "~%d" $modified) }}{{ end }}'
    '{{ if gt .Working.Untracked 0 }}{{ $parts = append $parts (printf "?%d" .Working.Untracked) }}{{ end }}'
    '{{ if gt .Working.Unmerged 0 }}{{ $parts = append $parts (printf "!%d" .Working.Unmerged) }}{{ end }}'
    '{{ $color := "changes" }}{{ if gt .Working.Unmerged 0 }}{{ $color = "error" }}{{ end }}'
    "{{ if $parts }}"
    f"<p:{{{{ $color }}}},transparent>{BLOCK_START}</>"
    '<p:ink,p:{{ $color }}>{{ join " " $parts }}</>'
    f"<p:{{{{ $color }}}},transparent>{BLOCK_END}</>"
    "{{ end }}"
)
# The icon beside the path: Nerd Font glyph, lower-case folder names. The deepest known folder decides, so
# a subfolder keeps the icon of its parent. The Polish names are the ones that Linux desktops create.
FOLDER_ICONS = (
    ("\uf401", "repos repositories repo projects projekty github gitlab workspace"),
    ("\uf489", "scripts script skrypty bin"),
    ("\uf121", "src source lib code"),
    ("\uf15c", "documents dokumenty docs doc notes notatki"),
    ("\uf03e", "pictures obrazy images image img photos screenshots wallpapers assets"),
    ("\uf03d", "videos wideo filmy movies"),
    ("\uf001", "music muzyka audio"),
    ("\uf019", "downloads pobrane"),
    ("\uf108", "desktop pulpit"),
    ("\uf1c0", "data dane datasets database sql"),
    ("\uf0c3", "tests test"),
    ("\uf013", "config .config etc settings"),
    ("\uf09b", ".github"),
    ("\uf084", ".ssh .gnupg keys"),
    ("\uf187", "archive archives archiwum backup backups"),
    ("\uf0c2", "onedrive dropbox"),
    ("\uf0a0", "mnt media volumes"),
)
HOME_ICON = "\uf015"
FOLDER_ICON = "\uf07b"
REPOSITORY_ICON = FOLDER_ICONS[0][0]
# An invisible sign that oh my posh puts before the root of a repository. The template finds the
# repository by it, without waiting for the git segment.
REPOSITORY_MARK = "\u2060"
PATH_TEMPLATE = (
    "{{ $icons := dict "
    + " ".join(f'"{name}" "{icon}"' for icon, names in FOLDER_ICONS for name in names.split())
    + " }}"
    f'{{{{ $icon := "{FOLDER_ICON}" }}}}{{{{ $folders := .Location }}}}'
    f'{{{{ if eq .Path "~" }}}}{{{{ $icon = "{HOME_ICON}" }}}}{{{{ end }}}}'
    f'{{{{ if contains "{REPOSITORY_MARK}" .Path }}}}{{{{ $icon = "{REPOSITORY_ICON}" }}}}'
    f'{{{{ $folders = last (splitList "{REPOSITORY_MARK}" .Path) }}}}{{{{ end }}}}'
    '{{ range splitList "/" (replace "\\\\" "/" $folders) }}'
    "{{ with get $icons (lower .) }}{{ $icon = . }}{{ end }}{{ end }}"
    f'{{{{ $icon }}}} {{{{ replace "{REPOSITORY_MARK}" "" .Path }}}}'
    "{{ if not .Writable }} \uf023{{ end }}"
)
PYTHON_TEMPLATE = (
    "\ue73c {{ if .Venv }}{{ .Venv }} {{ end }}"
    "{{ if .Error }}?{{ else }}{{ .Major }}.{{ .Minor }}{{ end }}"
)
SESSION_TEMPLATE = "{{ if .SSHSession }}{{ .UserName }}@{{ .HostName }}{{ end }}"
DOCKER_TEMPLATE = '{{ if ne .Context "default" }}\uf308 {{ .Context }}{{ end }}'
TRANSIENT_COLOR = "{{ if gt .Code 0 }}p:error{{ else }}p:prompt{{ end }}"


def block(kind, color, template, start=BLOCK_START, end=BLOCK_END, **settings):
    """Build one segment. The gap between two blocks is part of their start or end."""
    return {
        "type": kind,
        "style": "diamond",
        "leading_diamond": start,
        "trailing_diamond": end,
        "foreground": "p:ink",
        "background": f"p:{color}",
        "template": template,
        **settings,
    }


def build_prompt(colors):
    gap_after = {"end": BLOCK_END + " "}
    gap_before = {"start": " " + BLOCK_START}
    left = [
        block("session", "remote", SESSION_TEMPLATE, **gap_after),
        block("path", "path", PATH_TEMPLATE, **gap_after, options={
            "style": "agnoster_git",
            "max_width": PATH_WIDTH,
            "folder_icon": "…",
            "gitdir_format": f"{REPOSITORY_MARK}%s",
        }),
        block("git", "git", GIT_TEMPLATE, end="", placeholder=f"\ue725 …{GIT_END}", options={
            "native_status": True,
            "branch_icon": "",
        }),
    ]
    right = [
        block("python", "environment", PYTHON_TEMPLATE, **gap_before, placeholder="", options={
            "display_mode": "context",
            "folder_name_fallback": False,
            "default_venv_names": [],
            "tooling": ["python", "python3"],
        }),
        block("docker", "container", DOCKER_TEMPLATE, **gap_before, placeholder=""),
        block("executiontime", "duration", "\uf252 {{ .FormattedMs }}", **gap_before, options={
            "threshold": SLOW_COMMAND_MS,
            "style": "austin",
        }),
    ]
    sign = [
        block("status", "error", "{{ .Code }}", **gap_after),
        {
            "type": "text",
            "style": "plain",
            "foreground": "p:prompt",
            "foreground_templates": ["{{ if gt .Code 0 }}p:error{{ end }}"],
            "template": "❯ ",
        },
    ]
    return {
        "$schema": "https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes/schema.json",
        "version": 4,
        "final_space": False,
        "streaming": STREAMING_TIMEOUT_MS,
        "palette": {"ink": colors["background"], **{name: colors[name] for name in PROMPT_COLORS}},
        "blocks": [
            {"type": "prompt", "alignment": "left", "newline": True, "segments": left},
            {"type": "prompt", "alignment": "right", "overflow": "hide", "segments": right},
            {"type": "prompt", "alignment": "left", "newline": True, "segments": sign},
        ],
        "transient_prompt": {
            "foreground": "p:prompt",
            "foreground_templates": [TRANSIENT_COLOR],
            "background": "transparent",
            "template": "❯ ",
        },
        "secondary_prompt": {
            "foreground": "p:muted",
            "background": "transparent",
            "template": "∙ ",
        },
    }
