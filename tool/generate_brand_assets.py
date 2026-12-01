"""Generates LocalMind's in-app logos, app icons and fonts from the sources.

Sources:
  assets/logo_square.png        brand symbol on a soft white tile
  assets/logo_with_title.png    symbol and "LocalMind" wordmark
  <google-sans>                 GoogleSans[GRAD,opsz,wght].ttf from
                                https://github.com/google/fonts/tree/main/ofl/googlesans
                                (SIL Open Font License 1.1)

Usage (needs Pillow and fontTools):
  python3 tool/generate_brand_assets.py --google-sans path/to/GoogleSans.ttf
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
BRAND = ROOT / "assets" / "brand"
FONTS = ROOT / "assets" / "fonts"
MAC_ICONS = ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
WINDOWS_ICON = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"

# Latin, Latin-1, Latin Extended-A/B, Greek, Cyrillic, general punctuation,
# currency, arrows and a few symbols used in the UI.
FONT_UNICODES = [
    *range(0x0020, 0x0250),
    *range(0x0370, 0x0400),
    *range(0x0400, 0x0530),
    *range(0x2000, 0x2070),
    *range(0x20A0, 0x20C0),
    *range(0x2190, 0x2200),
    0x2022, 0x2026, 0x2122, 0x2713, 0x2715,
]
FONT_WEIGHTS = {400: "Regular", 500: "Medium", 600: "SemiBold"}

# The subset fonts are a Modified Version under the OFL. Google's trademark
# notice asks that modified versions not be presented as "Google Sans", so
# they get their own family name. The OFL and copyright stay with the files.
FONT_FAMILY = "LocalMind Sans"


def symbol() -> Image.Image:
    """The brand symbol alone on a transparent background, trimmed."""
    tile = Image.open(ROOT / "assets" / "logo_square.png").convert("RGBA")
    # The tile and its shadow are faint (low alpha); the symbol's strokes are
    # nearly opaque. Keep the strokes and their anti-aliased edges only.
    alpha = tile.getchannel("A").point(
        lambda a: 0 if a < 150 else min(255, (a - 150) * 255 // 90)
    )
    tile.putalpha(alpha)
    return tile.crop(alpha.getbbox())


def wordmark() -> Image.Image:
    image = Image.open(ROOT / "assets" / "logo_with_title.png").convert("RGBA")
    return image.crop(image.getchannel("A").getbbox())


def fit(image: Image.Image, size: int) -> Image.Image:
    """Scales [image] into a transparent [size]×[size] square, centred."""
    scale = size / max(image.size)
    scaled = image.resize(
        (round(image.width * scale), round(image.height * scale)),
        Image.LANCZOS,
    )
    canvas = Image.new("RGBA", (size, size))
    canvas.alpha_composite(
        scaled, ((size - scaled.width) // 2, (size - scaled.height) // 2)
    )
    return canvas


def app_icon(mark: Image.Image, size: int = 1024) -> Image.Image:
    """Symbol on an opaque white rounded tile with a soft shadow, laid out on
    Apple's 1024 px icon grid (824 px tile)."""
    icon = Image.new("RGBA", (size, size))
    inset, radius = 100, 185
    shadow = Image.new("RGBA", (size, size))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (inset, inset + 12, size - inset, size - inset + 12),
        radius,
        fill=(11, 13, 18, 70),
    )
    icon.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(18)))
    ImageDraw.Draw(icon).rounded_rectangle(
        (inset, inset, size - inset, size - inset), radius, fill="white"
    )
    glyph = fit(mark, 560)
    icon.alpha_composite(glyph, ((size - 560) // 2, (size - 560) // 2 + 8))
    return icon


def write_images() -> None:
    BRAND.mkdir(parents=True, exist_ok=True)
    mark = symbol()
    fit(mark, 512).save(BRAND / "symbol.png", optimize=True)
    word = wordmark()
    word.resize((960, round(word.height * 960 / word.width)), Image.LANCZOS).save(
        BRAND / "wordmark.png", optimize=True
    )

    icon = app_icon(mark)
    for size in (16, 32, 64, 128, 256, 512, 1024):
        icon.resize((size, size), Image.LANCZOS).save(
            MAC_ICONS / f"app_icon_{size}.png", optimize=True
        )
    icon.save(
        WINDOWS_ICON,
        sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)],
    )


def write_fonts(variable_font: Path) -> None:
    from fontTools import subset
    from fontTools.ttLib import TTFont
    from fontTools.varLib import instancer

    FONTS.mkdir(parents=True, exist_ok=True)
    for weight, style in FONT_WEIGHTS.items():
        font = instancer.instantiateVariableFont(
            TTFont(variable_font), {"wght": weight, "opsz": 18, "GRAD": 0}
        )
        options = subset.Options()
        options.layout_features = ["*"]
        options.name_IDs = ["*"]
        options.notdef_outline = True
        subsetter = subset.Subsetter(options)
        subsetter.populate(unicodes=FONT_UNICODES)
        subsetter.subset(font)
        rename(font, style)
        font.save(FONTS / f"LocalMindSans-{style}.ttf")


def rename(font, style: str) -> None:
    names = font["name"]
    postscript = f"{FONT_FAMILY.replace(' ', '')}-{style}"
    for name_id in (16, 17, 21, 22, 25):
        names.removeNames(nameID=name_id)
    for name_id, value in {
        1: f"{FONT_FAMILY} {style}" if style != "Regular" else FONT_FAMILY,
        2: "Regular",
        3: f"{postscript};derived-from-Google-Sans",
        4: f"{FONT_FAMILY} {style}",
        6: postscript,
        16: FONT_FAMILY,
        17: style,
    }.items():
        names.setName(value, name_id, 3, 1, 0x409)
        names.setName(value, name_id, 1, 0, 0)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--google-sans", type=Path, help="variable font file")
    args = parser.parse_args()
    write_images()
    if args.google_sans:
        write_fonts(args.google_sans)


if __name__ == "__main__":
    main()
