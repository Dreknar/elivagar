"""Color themes for the shell and the command line tools."""
from color_roles import split_channels

# File groups: accent, extensions. Used by LS_COLORS, which also colors fd, fzf-tab and completion.
FILE_GROUPS = {
    "olive": "csv tsv parquet xlsx ods",
    "settings": "json jsonl yaml yml toml ini cfg conf env",
    "blue": "py ipynb sql sh bash zsh js ts go rs",
    "bone": "md txt rst pdf docx",
    "rose": "png jpg jpeg webp gif svg ico mp4 mkv mov",
    "violet": "mp3 flac ogg wav",
    "archive": "zip tar gz bz2 xz zst 7z rar deb rpm dmg",
    "muted": "log bak tmp lock pyc swp",
}


def rgb(color, layer=38):
    return ";".join(str(value) for value in (layer, 2, *split_channels(color)))


def build_shell(colors):
    file_types = {
        "di": f"1;{rgb(colors['blue'])}", "ln": rgb(colors["ice"]), "ex": rgb(colors["green"]),
        "or": f"4;{rgb(colors['red'])}", "mi": rgb(colors["red"]), "pi": rgb(colors["muted"]),
        "so": rgb(colors["muted"]), "bd": rgb(colors["orange"]), "cd": rgb(colors["orange"]),
        "su": rgb(colors["orange"]), "sg": rgb(colors["orange"]), "tw": f"1;{rgb(colors['teal'])}",
        "ow": f"1;{rgb(colors['teal'])}", "st": f"1;{rgb(colors['blue'])}",
    }
    entries = [f"{key}={value}" for key, value in file_types.items()]
    for accent, extensions in FILE_GROUPS.items():
        entries += [f"*.{extension}={rgb(colors[accent])}" for extension in extensions.split()]
    fzf = {
        "fg": "text_muted", "bg": "-1", "hl": "gold", "fg+": "text", "bg+": "selection", "hl+": "gold",
        "gutter": "-1", "prompt": "prompt", "pointer": "prompt", "marker": "green", "spinner": "git",
        "info": "muted", "header": "ice", "border": "line", "separator": "line",
        "scrollbar": "border", "label": "text_subtle", "query": "text", "preview-border": "line",
    }
    fzf_colors = ",".join(f"{key}:{name if name == '-1' else colors[name]}" for key, name in fzf.items())
    highlights = {
        "default": f"fg={colors['text']}",
        "unknown-token": f"fg={colors['red']}",
        "reserved-word": f"fg={colors['blue']},bold",
        "alias": f"fg={colors['gold']}",
        "suffix-alias": f"fg={colors['gold']}",
        "global-alias": f"fg={colors['gold']}",
        "builtin": f"fg={colors['gold']}",
        "function": f"fg={colors['gold']}",
        "command": f"fg={colors['gold']}",
        "hashed-command": f"fg={colors['gold']}",
        "arg0": f"fg={colors['gold']}",
        "precommand": f"fg={colors['blue']},bold",
        "commandseparator": f"fg={colors['git']}",
        "autodirectory": f"fg={colors['blue']},underline",
        "path": f"fg={colors['path']},underline",
        "path_prefix": f"fg={colors['path']}",
        "globbing": f"fg={colors['violet']}",
        "history-expansion": f"fg={colors['violet']}",
        "single-hyphen-option": f"fg={colors['bone']}",
        "double-hyphen-option": f"fg={colors['bone']}",
        "single-quoted-argument": f"fg={colors['olive']}",
        "double-quoted-argument": f"fg={colors['olive']}",
        "dollar-quoted-argument": f"fg={colors['olive']}",
        "back-quoted-argument-delimiter": f"fg={colors['git']}",
        "command-substitution-delimiter": f"fg={colors['git']}",
        "process-substitution-delimiter": f"fg={colors['git']}",
        "dollar-double-quoted-argument": f"fg={colors['violet']}",
        "back-double-quoted-argument": f"fg={colors['orange']}",
        "back-dollar-quoted-argument": f"fg={colors['orange']}",
        "assign": f"fg={colors['violet']}",
        "redirection": f"fg={colors['git']}",
        "comment": f"fg={colors['muted']}",
    }
    # null, false, true, numbers, strings, arrays, objects, object keys
    jq_names = ("muted", "boolean", "boolean", "rose", "olive", "text_muted", "text_muted", "blue")
    lines = [
        f"export BAT_THEME='{colors.title}'",
        f"export LS_COLORS='{':'.join(entries)}'",
        f"export JQ_COLORS='{':'.join(rgb(colors[name]) for name in jq_names)}'",
        f"ELIVAGAR_FZF_COLORS='--color={colors.variant},{fzf_colors}'",
        f"ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg={colors['muted']}'",
        f"HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_FOUND='fg={colors['text']},bg={colors['selection']}'",
        f"HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_NOT_FOUND='fg={colors['text']},bg={colors['danger_solid']}'",
        "typeset -gA ZSH_HIGHLIGHT_STYLES",
        "ZSH_HIGHLIGHT_STYLES+=(",
        *(f"  {name} '{style}'" for name, style in highlights.items()),
        ")",
    ]
    return "\n".join(lines) + "\n"


def build_eza(colors):
    sections = {
        "filekinds": {
            "normal": "text", "directory": "blue", "symlink": "ice", "pipe": "muted", "block_device": "orange",
            "char_device": "orange", "socket": "muted", "special": "violet", "executable": "green",
            "mount_point": "teal",
        },
        "perms": {
            **{f"{who}_{what}": color for who in ("user", "group", "other")
               for what, color in (("read", "gold"), ("write", "red"))},
            "user_execute_file": "green", "user_execute_other": "green", "group_execute": "green",
            "other_execute": "green", "special_user_file": "violet", "special_other": "violet",
            "attribute": "muted",
        },
        "size": {
            "major": "text_muted", "minor": "text_muted", "number_byte": "text_subtle",
            "number_kilo": "ice", "number_mega": "blue", "number_giga": "gold", "number_huge": "orange",
            "unit_byte": "muted", "unit_kilo": "muted", "unit_mega": "muted", "unit_giga": "muted",
            "unit_huge": "muted",
        },
        "users": {
            "user_you": "text_muted", "user_root": "red", "user_other": "rose",
            "group_yours": "text_subtle", "group_other": "rose", "group_root": "red",
        },
        "links": {"normal": "text_subtle", "multi_link_file": "teal"},
        "git": {
            "new": "green", "modified": "gold", "deleted": "red", "renamed": "teal",
            "typechange": "violet", "ignored": "muted", "conflicted": "orange",
        },
        "git_repo": {
            "branch_main": "git", "branch_other": "violet", "git_clean": "green", "git_dirty": "orange",
        },
        "file_type": {
            "image": "rose", "video": "rose", "music": "violet", "lossless": "violet", "crypto": "red",
            "document": "bone", "compressed": "archive", "temp": "muted", "compiled": "muted",
            "build": "gold", "source": "text",
        },
    }
    top_level = {
        "punctuation": "muted", "date": "text_subtle", "inode": "muted", "blocks": "muted", "header": "text_subtle",
        "octal": "teal", "flags": "violet", "symlink_path": "ice", "control_char": "orange",
        "broken_symlink": "red", "broken_path_overlay": "red",
    }
    lines = ["colourful: true"]
    for section, entries in sections.items():
        lines.append(f"{section}:")
        for key, name in entries.items():
            bold = ", is_bold: true" if key == "directory" else ""
            lines.append(f'  {key}: {{foreground: "{colors[name]}"{bold}}}')
    lines += [f'{key}: {{foreground: "{colors[name]}"}}' for key, name in top_level.items()]
    return "\n".join(lines) + "\n"


def build_btop(colors):
    entries = {
        "main_bg": "background", "main_fg": "text", "title": "text", "hi_fg": "gold",
        "selected_bg": "selection", "selected_fg": "text", "inactive_fg": "muted",
        "graph_text": "text_subtle", "meter_bg": "surface_raised", "proc_misc": "ice",
        "cpu_box": "primary_border", "mem_box": "success_border", "net_box": "info_border",
        "proc_box": "neutral_border", "div_line": "line",
    }
    gradients = {
        "temp": ("blue", "gold", "red"), "cpu": ("blue", "gold", "red"), "process": ("blue", "gold", "red"),
        "free": ("green", "green", "green"), "cached": ("git", "git", "git"),
        "available": ("teal", "teal", "teal"), "used": ("gold", "orange", "red"),
        "download": ("blue", "blue", "ice"), "upload": ("violet", "violet", "rose"),
    }
    for name, steps in gradients.items():
        entries.update({f"{name}_{step}": color for step, color in zip(("start", "mid", "end"), steps)})
    return "".join(f'theme[{key}]="{colors[name]}"\n' for key, name in entries.items())


def build_delta(colors):
    options = {
        colors.variant: "true",
        "syntax-theme": colors.title,
        "file-style": f"{colors['gold']} bold",
        "file-decoration-style": f"{colors['line']} ul",
        "hunk-header-style": "line-number syntax",
        "hunk-header-decoration-style": "none",
        "hunk-header-line-number-style": colors["git"],
        "minus-style": f"syntax {colors['diff_removed_fill']}",
        "minus-emph-style": f"syntax {colors['diff_removed_highlight']}",
        "plus-style": f"syntax {colors['diff_added_fill']}",
        "plus-emph-style": f"syntax {colors['diff_added_highlight']}",
        "line-numbers-minus-style": colors["red"],
        "line-numbers-plus-style": colors["green"],
        "line-numbers-zero-style": colors["muted"],
        "line-numbers-left-style": colors["line"],
        "line-numbers-right-style": colors["line"],
        "blame-palette": f"{colors['background']} {colors['surface']} {colors['surface_raised']}",
        "map-styles": f"bold purple => syntax {colors['primary_fill']}, bold cyan => syntax {colors['info_fill']}",
    }
    # The quotes matter: git reads an unquoted # as the start of a comment.
    return "[delta]\n" + "".join(f'\t{key} = "{value}"\n' for key, value in options.items())


def build_lazygit(colors):
    theme = {
        "activeBorderColor": ("gold", "bold"), "inactiveBorderColor": ("border",),
        "searchingActiveBorderColor": ("git", "bold"), "optionsTextColor": ("blue",),
        "selectedLineBgColor": ("selection",), "inactiveViewSelectedLineBgColor": ("surface_raised",),
        "cherryPickedCommitFgColor": ("primary_on_solid",), "cherryPickedCommitBgColor": ("primary_solid",),
        "markedBaseCommitFgColor": ("warning_on_solid",), "markedBaseCommitBgColor": ("warning_solid",),
        "unstagedChangesColor": ("red",), "defaultFgColor": ("text",),
    }
    lines = ["gui:", f"  colorScheme: {colors.variant}", "  theme:"]
    for key, (name, *attributes) in theme.items():
        lines.append(f"    {key}:")
        lines += [f"      - '{colors[name]}'", *(f"      - {attribute}" for attribute in attributes)]
    lines += ["  authorColors:", f"    '*': '{colors['ice']}'"]
    return "\n".join(lines) + "\n"


def build_lazydocker(colors):
    theme = {
        "activeBorderColor": ("gold", "bold"), "inactiveBorderColor": ("border",),
        "selectedLineBgColor": ("selection",), "optionsTextColor": ("blue",),
    }
    lines = ["gui:", "  returnImmediately: true", "  theme:"]
    for key, (name, *attributes) in theme.items():
        lines.append(f"    {key}:")
        lines += [f"      - '{colors[name]}'", *(f"      - {attribute}" for attribute in attributes)]
    lines += ["logs:", "  since: '60m'", "  tail: '300'"]
    return "\n".join(lines) + "\n"


def build_yazi(colors, text_mate_path):
    def style(foreground=None, background=None, *attributes):
        parts = [f'fg = "{colors[foreground]}"'] if foreground else []
        parts += [f'bg = "{colors[background]}"'] if background else []
        parts += [f"{attribute} = true" for attribute in attributes]
        return "{ " + ", ".join(parts) + " }"

    frame = style("border")
    sections = {
        "mgr": {
            "cwd": style("path"), "find_keyword": style("gold", None, "bold", "underline"),
            "find_position": style("violet", None, "bold"), "symlink_target": style("ice", None, "italic"),
            "marker_copied": style("green", "green"), "marker_cut": style("red", "red"),
            "marker_marked": style("ice", "ice"), "marker_selected": style("gold", "gold"),
            "count_copied": style("success_on_solid", "success_solid"),
            "count_cut": style("danger_on_solid", "danger_solid"),
            "count_selected": style("warning_on_solid", "warning_solid"),
            "border_style": style("line"), "syntect_theme": f'"{text_mate_path}"',
        },
        "tabs": {
            "active": style("primary_on_solid", "primary_solid", "bold"),
            "inactive": style("text_subtle", "surface_raised"),
        },
        "mode": {
            "normal_main": style("primary_on_solid", "primary_solid", "bold"),
            "normal_alt": style("blue", "surface_raised"),
            "select_main": style("warning_on_solid", "warning_solid", "bold"),
            "select_alt": style("gold", "surface_raised"),
            "unset_main": style("danger_on_solid", "danger_solid", "bold"),
            "unset_alt": style("red", "surface_raised"),
        },
        "indicator": {
            "parent": style(None, "surface_raised"), "current": style(None, "selection", "bold"),
            "preview": style(None, "surface_raised"),
        },
        "status": {
            "perm_sep": style("muted"), "perm_type": style("blue"), "perm_read": style("gold"),
            "perm_write": style("red"), "perm_exec": style("green"),
            "progress_label": style("text", None, "bold"),
            "progress_normal": style("success_solid", "surface_raised"),
            "progress_error": style("danger_solid", "surface_raised"),
        },
        "which": {
            "border": frame, "cand": style("gold"), "rest": style("muted"), "desc": style("text"),
            "separator_style": style("muted"),
        },
        "confirm": {
            "border": style("primary_border"), "title": style("blue"),
            "btn_yes": style("primary_on_solid", "primary_solid"), "btn_no": style("text_subtle"),
        },
        "spot": {
            "border": frame, "title": style("blue"), "tbl_col": style("blue"),
            "tbl_cell": style("text", "selection"),
        },
        "notify": {
            "title_info": style("green"), "title_warn": style("gold"), "title_error": style("red"),
        },
        "pick": {"border": frame, "active": style("gold", None, "bold"), "inactive": style("text")},
        "input": {
            "border": style("primary_border"), "title": style("blue"), "value": style("text"),
            "selected": style("text", "selection"),
        },
        "cmp": {"border": frame, "active": style("text", "selection"), "inactive": style("text")},
        "tasks": {"border": frame, "title": style("blue"), "hovered": style("gold", None, "bold")},
        "help": {
            "border": frame, "chord": style("gold"), "action": style("text"),
            "hovered": style("text", "selection", "bold"),
        },
    }
    rules = [
        ('mime = "image/*"', "rose"), ('mime = "{audio,video}/*"', "violet"),
        ('mime = "application/{zip,rar,7z*,tar,gzip,xz,zstd,bzip*,lzma,compress,archive,cpio,arj,xar,ms-cab*}"',
         "archive"),
        ('url = "*.{csv,tsv,parquet}"', "olive"), ('url = "*.{json,yaml,yml,toml}"', "settings"),
        ('url = "*", is = "orphan"', "red"), ('url = "*", is = "exec"', "green"),
        ('url = "*/"', "blue"), ('url = "*"', "text"),
    ]
    lines = []
    for section, entries in sections.items():
        lines += [f"[{section}]", *(f"{key} = {value}" for key, value in entries.items()), ""]
    lines += ["[filetype]", "rules = ["]
    lines += [f'  {{ {condition}, fg = "{colors[name]}" }},' for condition, name in rules]
    return "\n".join(lines + ["]"]) + "\n"


def build_atuin(colors):
    meanings = {
        "AlertInfo": "green", "AlertWarn": "gold", "AlertError": "red", "Annotation": "muted", "Base": "text",
        "Guidance": "ice", "Important": "gold", "Title": "blue", "Muted": "muted", "SyntaxCommand": "gold",
        "SyntaxFlag": "bone", "SyntaxString": "olive", "SyntaxVariable": "violet", "SyntaxOperator": "git",
        "SyntaxComment": "muted",
    }
    lines = ["[theme]", 'name = "elivagar"', "", "[colors]"]
    return "\n".join(lines + [f'{key} = "{colors[name]}"' for key, name in meanings.items()]) + "\n"


def build_tmux(colors):
    solid = f"#[fg={colors['primary_on_solid']},bg={colors['primary_solid']},bold]"
    window = f"fg={colors['text_subtle']},bg={colors['surface']}"
    options = {
        "status-style": window,
        "status-left": f"{solid} #S #[default] ",
        "status-right": f"#{{?client_prefix,#[fg={colors['gold']}]prefix ,}}"
                        f"#[fg={colors['ice']}]#{{=/40/…:pane_title}} #[fg={colors['muted']}]%H:%M ",
        "window-status-format": " #I #W#{?window_flags,#F, } ",
        "window-status-current-format": " #I #W#{?window_flags,#F, } ",
        "window-status-current-style": f"fg={colors['text']},bg={colors['selection']},bold",
        "window-status-activity-style": f"fg={colors['gold']},bg={colors['surface']}",
        "window-status-separator": "",
        "pane-border-style": f"fg={colors['line']}",
        "pane-active-border-style": f"fg={colors['gold']}",
        "message-style": f"fg={colors['text']},bg={colors['selection']}",
        "message-command-style": f"fg={colors['text']},bg={colors['surface_raised']}",
        "mode-style": f"fg={colors['text']},bg={colors['selection']}",
        "copy-mode-match-style": f"fg={colors['text']},bg={colors['diff_modified_highlight']}",
        "copy-mode-current-match-style": f"fg={colors['warning_on_solid']},bg={colors['warning_solid']}",
        "display-panes-active-colour": colors["gold"],
        "display-panes-colour": colors["muted"],
        "clock-mode-colour": colors["blue"],
    }
    return "".join(f'set -g {key} "{value}"\n' for key, value in options.items())


def build_jnv(colors):
    def foreground(name, *attributes):
        suffix = f",attr={'|'.join(attributes)}" if attributes else ""
        return f"fg={colors[name]}{suffix}"

    return f"""no_hint = false

[editor.on_focus]
prefix = "❯ "
prefix_style = "{foreground('prompt', 'bold')}"
active_char_style = "fg={colors['background']},bg={colors['prompt']}"
inactive_char_style = "{foreground('text')}"

[editor.on_defocus]
prefix = "❯ "
prefix_style = "{foreground('muted')}"
active_char_style = "{foreground('muted')}"
inactive_char_style = "{foreground('muted')}"

[json.stream]
indent = 2
curly_brackets_style = "{foreground('text_muted')}"
square_brackets_style = "{foreground('text_muted')}"
key_style = "{foreground('blue')}"
string_value_style = "{foreground('olive')}"
number_value_style = "{foreground('rose')}"
boolean_value_style = "{foreground('boolean', 'bold')}"
null_value_style = "{foreground('boolean', 'bold')}"

[completion.listbox]
lines = 5
cursor = "❯ "
active_item_style = "fg={colors['text']},bg={colors['selection']}"
inactive_item_style = "{foreground('text_subtle')}"
"""


def build_tlrc(colors):
    styles = {
        "title": ("blue", "bold"), "description": ("text",), "bullet": ("ice",), "example": ("gold",),
        "url": ("blue", "underline"), "inline_code": ("olive",), "placeholder": ("violet", "italic"),
    }
    lines = ["[output]", "compact = true", ""]
    for section, (name, *attributes) in styles.items():
        lines += [f"[style.{section}]", f'color = {{ hex = "{colors[name]}" }}', 'background = "default"']
        lines += [f"{name} = {str(name in attributes).lower()}" for name in ("bold", "italic", "underline")]
        lines.append("")
    return "\n".join(lines)


def build_ripgrep(colors):
    styles = {"path": "blue", "line": "muted", "column": "muted", "match": "gold"}
    lines = ["--smart-case", "--hidden", "--glob=!.git/", "--max-columns=300", "--max-columns-preview"]
    for kind, name in styles.items():
        channels = ",".join(str(value) for value in split_channels(colors[name]))
        lines += [f"--colors={kind}:none", f"--colors={kind}:fg:{channels}"]
    return "\n".join([*lines, "--colors=match:style:bold"]) + "\n"


def build_pretty(colors):
    names = {
        "line": "line", "header": "gold", "muted": "muted", "key": "blue",
        "good": "green", "warning": "gold", "bad": "red",
    }
    return {key: colors[name] for key, name in names.items()}


def build_iterm(variants):
    """Build one iTerm2 profile that follows the system appearance."""
    def component(color):
        red, green, blue = (value / 255 for value in split_channels(color))
        return {"Color Space": "sRGB", "Red Component": red, "Green Component": green,
                "Blue Component": blue, "Alpha Component": 1}

    profile = {
        "Name": "Elivagar",
        "Guid": "elivagar-nine-realms",
        "Dynamic Profile Parent Name": "Default",
        "Use Separate Colors for Light and Dark Mode": True,
        "Normal Font": "MapleMono-NF-Regular 14",
    }
    for colors in variants:
        named = {
            "Background": "background", "Foreground": "text", "Bold": "text", "Cursor": "prompt",
            "Cursor Text": "background", "Cursor Guide": "line_highlight", "Selection": "selection",
            "Selected Text": "text", "Link": "link", "Badge": "text_disabled",
        }
        for suffix in ([" (Dark)", ""] if colors.variant == "dark" else [" (Light)"]):
            for key, name in named.items():
                profile[f"{key} Color{suffix}"] = component(colors[name])
            for index, color in enumerate(colors.ansi()):
                profile[f"Ansi {index} Color{suffix}"] = component(color)
    return {"Profiles": [profile]}


def build_windows_terminal(variants):
    """Build a Windows Terminal fragment with one color scheme for each variant."""
    names = ("black", "red", "green", "yellow", "blue", "purple", "cyan", "white")
    keys = [*names, *(f"bright{name.capitalize()}" for name in names)]
    return {"schemes": [{
        "name": colors.title,
        "background": colors["background"],
        "foreground": colors["text"],
        "cursorColor": colors["prompt"],
        "selectionBackground": colors["selection"],
        **dict(zip(keys, colors.ansi(), strict=True)),
    } for colors in variants]}
