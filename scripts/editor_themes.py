"""Syntax highlighting: bat, delta, yazi (tmTheme), Glow and the Fresh editor."""
import plistlib

from color_roles import split_channels
from syntax_rules import STYLES, TOKEN_RULES

STRUCTURE_SCOPES = {
    # bat uses Sublime Text grammars, which name a few things differently.
    "key": "meta.mapping.key string; meta.mapping.key punctuation.definition.string; "
           "meta.structure.dictionary.key string; entity.name.tag.yaml; "
           "string.unquoted.plain.out.yaml entity.name.tag.yaml",
    "keyword": "keyword.control.import; keyword.other.dockerfile; storage.type.dockerfile",
    "option": "variable.parameter.option.shell; variable.parameter.option",
    "language_constant": "constant.language.boolean; constant.language.null",
    "float": "constant.numeric.value.float; constant.numeric.float.decimal",
}


def style_color(colors, style):
    return colors[STYLES[style][colors.index]] if style in STYLES else colors[style]


def build_text_mate(colors):
    settings = [{"settings": {
        "background": colors["background"],
        "foreground": colors["text"],
        "caret": colors["prompt"],
        "selection": colors["selection"],
        "lineHighlight": colors["surface_raised"],
        "gutter": colors["background"],
        "gutterForeground": colors["muted"],
        "findHighlight": colors["gold"],
    }}]
    rules = [rule for rule in TOKEN_RULES if not rule[0].startswith("CSV")]
    rules += [(f"Sublime {style}", style, scopes) for style, scopes in STRUCTURE_SCOPES.items()]
    for name, style, scopes in rules:
        settings.append({"name": name, "scope": scopes.replace(";", ","), "settings": {
            "foreground": style_color(colors, style),
            "fontStyle": STYLES[style][2].replace("strikethrough", ""),
        }})
    return plistlib.dumps({"name": colors.title, "settings": settings}).decode()


def build_glow(colors):
    def paint(style):
        entry = {"color": style_color(colors, style)}
        font_style = STYLES[style][2] if style in STYLES else ""
        entry.update({name: True for name in ("bold", "italic", "underline") if name in font_style})
        return entry

    chroma = {
        "text": "variable", "comment": "comment", "comment_preproc": "decorator",
        "keyword": "keyword", "keyword_reserved": "keyword", "keyword_namespace": "keyword",
        "keyword_type": "type_builtin", "keyword_constant": "language_constant",
        "operator": "operator", "punctuation": "punctuation", "name": "variable",
        "name_builtin": "function_builtin", "name_tag": "key", "name_attribute": "attribute",
        "name_class": "type_definition", "name_constant": "constant", "name_variable": "variable",
        "name_decorator": "decorator", "name_function": "function", "literal_number": "integer",
        "literal_date": "date", "literal_string": "string", "literal_string_escape": "escape",
        "generic_deleted": "deleted", "generic_inserted": "inserted",
    }
    style = {
        "document": {"block_prefix": "\n", "block_suffix": "\n", "color": colors["text"], "margin": 2},
        "block_quote": {**paint("docstring"), "indent": 1, "indent_token": "│ "},
        "paragraph": {},
        "list": {"level_indent": 2},
        "heading": {**paint("heading"), "block_suffix": "\n"},
        "h1": {"prefix": " ", "suffix": " ", "bold": True,
               "color": colors["primary_on_solid"], "background_color": colors["primary_solid"]},
        "text": {},
        "strikethrough": {"crossed_out": True},
        "emph": {"italic": True},
        "strong": {"bold": True},
        "hr": {"color": colors["border_subtle"], "format": "\n--------\n"},
        "item": {"block_prefix": "• "},
        "enumeration": {"block_prefix": ". "},
        "task": {"ticked": "[✓] ", "unticked": "[ ] "},
        "link": paint("link"),
        "link_text": {"color": colors["ice"], "bold": True},
        "image": paint("link"),
        "image_text": {"color": colors["muted"], "format": "Image: {{.text}} →"},
        "code": {"prefix": " ", "suffix": " ", "color": style_color(colors, "string_unquoted"),
                 "background_color": colors["surface"]},
        "code_block": {"color": colors["text"], "margin": 2,
                       "chroma": {name: paint(style) for name, style in chroma.items()}},
        "table": {},
        "definition_list": {},
        "definition_term": {"bold": True},
        "definition_description": {"block_prefix": "\n→ "},
        "html_block": {},
        "html_span": {},
    }
    for level in range(2, 7):
        style[f"h{level}"] = {"prefix": "#" * level + " "}
    return style


FRESH_EDITOR = {
    "bg": "background", "fg": "text", "cursor": "prompt", "inactive_cursor": "text_disabled",
    "selection_bg": "selection", "current_line_bg": "line_highlight", "line_number_fg": "text_disabled",
    "line_number_bg": "background", "gutter_separator_fg": "border_subtle", "ruler_bg": "surface",
    "conflict_ours_bg": "primary_fill", "conflict_base_bg": "surface", "conflict_theirs_bg": "diff_modified_fill",
    "diff_add_bg": "diff_added_fill", "diff_add_highlight_bg": "diff_added_highlight",
    "diff_remove_bg": "diff_removed_fill", "diff_remove_highlight_bg": "diff_removed_highlight",
    "diff_modify_bg": "diff_modified_fill", "whitespace_indicator_fg": "border_subtle",
    "whitespace_indicator_selected_fg": "text_disabled", "bracket_match_fg": "prompt",
}
FRESH_RAINBOW = ("blue", "gold", "teal", "rose", "olive", "violet")
FRESH_UI = {
    "file_explorer_bg": "surface", "file_explorer_fg": "text_muted", "file_explorer_directory_fg": "blue",
    "file_explorer_border_fg": "border_subtle", "file_explorer_border_focused_fg": "primary_border",
    "file_explorer_current_fg": "gold", "file_explorer_indicator_fg": "muted",
    "file_explorer_pinned_bg": "surface_raised", "file_status_added_fg": "green",
    "file_status_modified_fg": "gold", "file_status_deleted_fg": "red", "file_status_renamed_fg": "teal",
    "file_status_untracked_fg": "olive", "file_status_conflicted_fg": "orange",
    "tab_active_fg": "text", "tab_active_bg": "background", "tab_inactive_fg": "text_subtle",
    "tab_inactive_bg": "surface", "tab_separator_bg": "surface", "tab_separator_fg": "border_subtle",
    "tab_close_hover_fg": "red", "tab_hover_bg": "surface_raised", "tab_drop_zone_bg": "selection",
    "tab_drop_zone_border": "primary_border",
    "menu_bg": "surface", "menu_fg": "text_muted", "menu_active_bg": "surface_raised", "menu_active_fg": "text",
    "menu_dropdown_bg": "surface", "menu_dropdown_fg": "text", "menu_highlight_bg": "selection",
    "menu_highlight_fg": "text", "menu_border_fg": "border_subtle", "menu_separator_fg": "border_subtle",
    "menu_hover_bg": "surface_raised", "menu_hover_fg": "text", "menu_disabled_fg": "text_disabled",
    "menu_disabled_bg": "surface",
    "status_bar_fg": "text_muted", "status_bar_bg": "surface", "status_palette_fg": "primary_on_solid",
    "status_palette_bg": "primary_solid", "status_separator_fg": "border_subtle",
    "status_separator_bg": "surface", "status_lsp_on_fg": "success_text", "status_lsp_on_bg": "surface",
    "status_lsp_actionable_fg": "warning_text", "status_lsp_actionable_bg": "surface",
    "status_warning_indicator_bg": "warning_solid", "status_warning_indicator_fg": "warning_on_solid",
    "status_warning_indicator_hover_bg": "warning_solid_hover",
    "status_warning_indicator_hover_fg": "warning_on_solid",
    "status_error_indicator_bg": "danger_solid", "status_error_indicator_fg": "danger_on_solid",
    "status_error_indicator_hover_bg": "danger_solid_hover", "status_error_indicator_hover_fg": "danger_on_solid",
    "prompt_fg": "text", "prompt_bg": "surface", "prompt_selection_fg": "text", "prompt_selection_bg": "selection",
    "popup_border_fg": "border", "popup_bg": "surface", "popup_text_fg": "text",
    "popup_selection_bg": "selection", "popup_selection_fg": "text", "list_drop_target_bg": "success_solid",
    "text_input_selection_bg": "selection", "settings_selected_bg": "selection", "settings_selected_fg": "text",
    "suggestion_bg": "surface", "suggestion_selected_bg": "selection",
    "help_bg": "surface", "help_fg": "text", "help_key_fg": "gold", "help_separator_fg": "border_subtle",
    "help_indicator_fg": "red", "help_indicator_bg": "surface", "inline_code_bg": "surface_raised",
    "split_separator_fg": "border_subtle", "split_separator_hover_fg": "primary_border",
    "scrollbar_track_fg": "surface", "scrollbar_thumb_fg": "surface_hover",
    "scrollbar_track_hover_fg": "surface_raised", "scrollbar_thumb_hover_fg": "border",
    "compose_margin_bg": "surface", "blame_header_fg": "text", "blame_header_bg": "surface_raised",
    "semantic_highlight_bg": "surface_raised", "tour_step_bg": "primary_fill",
    "terminal_bg": "background", "terminal_fg": "text",
}
FRESH_SEARCH = {
    "match_bg": "diff_modified_highlight", "match_fg": "text",
    "current_match_bg": "warning_solid", "current_match_fg": "warning_on_solid",
    "label_bg": "primary_solid", "label_fg": "primary_on_solid",
}
FRESH_DIAGNOSTIC = {
    "error_fg": "red", "error_bg": "danger_fill", "warning_fg": "gold", "warning_bg": "warning_fill",
    "info_fg": "blue", "info_bg": "primary_fill", "hint_fg": "text_subtle", "hint_bg": "surface",
}
FRESH_SYNTAX = {
    "keyword": "keyword", "string": "string", "comment": "comment", "function": "function", "type": "type",
    "variable": "variable", "variable_builtin": "self", "constant": "constant", "number": "integer",
    "property": "key", "attribute": "decorator", "operator": "operator",
    "punctuation_bracket": "punctuation", "punctuation_delimiter": "punctuation",
}


def build_fresh(colors):
    def resolve(section):
        return {key: split_channels(colors[name]) for key, name in section.items()}

    syntax = {}
    for key, style in FRESH_SYNTAX.items():
        color = split_channels(style_color(colors, style))
        modifiers = [name for name in STYLES[style][2].split() if name in ("bold", "italic")]
        syntax[key] = {"color": color, "modifier": modifiers} if modifiers else color
    editor = resolve(FRESH_EDITOR)
    editor["current_line_number_fg"] = {"color": split_channels(colors["prompt"]), "modifier": ["bold"]}
    for index, name in enumerate(FRESH_RAINBOW, start=1):
        editor[f"bracket_rainbow_{index}"] = split_channels(colors[name])
        editor[f"indent_rainbow_{index}"] = split_channels(colors["border_subtle"])
    ui_colors = resolve(FRESH_UI)
    names = ("black", "red", "green", "yellow", "blue", "magenta", "cyan", "white")
    for prefix in ("", "bright_"):
        for name in names:
            ui_colors[f"terminal_ansi_{prefix}{name}"] = split_channels(colors[f"ansi_{prefix}{name}"])
    return {
        "name": "elivagar",
        "editor": editor,
        "ui": ui_colors,
        "search": resolve(FRESH_SEARCH),
        "diagnostic": resolve(FRESH_DIAGNOSTIC),
        "syntax": syntax,
        "chrome": {"show_tilde": False, "tab_separator": "│"},
    }
