"""Colors of the Nine Realms palette, resolved for one variant."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PALETTE = json.loads((ROOT / "palette" / "nine_realms_palette.json").read_text())
VARIANTS = ("dark", "light")
MINIMUM_CONTRAST = 4.5

# Accent name: scale step in the dark and in the light variant.
ACCENTS = {
    "path": ("rune_200", "rune_800"),
    "git": ("rune_400", "rune_600"),
    "environment": ("fjord_500", "fjord_600"),
    "prompt": ("brass_400", "brass_700"),
    "changes": ("rust_400", "rust_600"),
    "container": ("kraken_400", "kraken_600"),
    "remote": ("thistle_400", "thistle_600"),
    "duration": ("iron_400", "iron_600"),
    "error": ("blood_400", "blood_600"),
    "blue": ("fjord_400", "fjord_600"),
    "ice": ("rune_300", "rune_700"),
    "indigo": ("kraken_300", "kraken_700"),
    "teal": ("verdigris_400", "verdigris_600"),
    "green": ("yggdrasil_400", "yggdrasil_600"),
    "olive": ("plague_400", "plague_600"),
    "gold": ("brass_400", "brass_700"),
    "orange": ("rust_400", "rust_600"),
    "red": ("blood_400", "blood_600"),
    "rose": ("thistle_400", "thistle_600"),
    "violet": ("warp_400", "warp_600"),
    "bone": ("bone_300", "bone_600"),
    "muted": ("iron_500", "iron_600"),
    "boolean": ("heather_400", "heather_600"),
    "archive": ("oak_400", "oak_600"),
    "settings": ("amber_400", "amber_700"),
}
# Frames and separators. They carry no text, so the contrast check leaves them out.
LINES = {"line": ("niflheim_700", "niflheim_300")}


class ColorRoles:
    """Looks up accents, palette roles and scale steps by name."""

    def __init__(self, variant):
        self.variant = variant
        self.index = VARIANTS.index(variant)
        self.title = f"Elivagar {variant.title()}"
        self.roles = PALETTE["themes"][variant]

    def __getitem__(self, name):
        steps = ACCENTS.get(name) or LINES.get(name)
        if steps:
            name = steps[self.index]
        return self.roles.get(name) or PALETTE["scales"][name]

    def pick(self, dark, light):
        """Return the color named by the argument of the current variant."""
        return self[(dark, light)[self.index]]

    def ansi(self):
        """Return the 16 terminal colors in their usual order."""
        names = ("black", "red", "green", "yellow", "blue", "magenta", "cyan", "white")
        return [self[f"ansi_{prefix}{name}"] for prefix in ("", "bright_") for name in names]


def split_channels(color):
    return [int(color[index:index + 2], 16) for index in (1, 3, 5)]


def get_luminance(color):
    channels = [value / 255 for value in split_channels(color)]
    linear = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels]
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


def get_contrast(first, second):
    lighter, darker = sorted((get_luminance(first), get_luminance(second)), reverse=True)
    return (lighter + 0.05) / (darker + 0.05)
