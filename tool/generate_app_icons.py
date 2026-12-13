#!/usr/bin/env python3
"""Generates branded PlanB app icons and splash assets for iOS and Android.

Design: Brand Blue (#002DFF) with crisp white bold Montserrat 'B' mark,
matching P10a's web PWA icons (`web/favicon.svg`, `web/icons/*`).
- iOS icons are strictly opaque RGB (no alpha channel) as required by App Store
  Connect.
- Android gets legacy mipmaps (`ic_launcher.png`), adaptive icon foregrounds
  (`ic_launcher_foreground.png` with safe-zone inset), and splash mark
  (`drawable-*/launch_logo.png`).
- iOS LaunchImage gets 1x/2x/3x rounded-square Brand Blue emblem.
"""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONT_PATH = ROOT / "assets" / "fonts" / "montserrat" / "Montserrat-Bold.ttf"
BRAND_BLUE = (0, 45, 255)
WHITE = (255, 255, 255)


def render_mark_rgba(
    size: int,
    *,
    background: tuple[int, int, int, int],
    corner_radius: int = 0,
    glyph_scale: float = 0.60,
) -> Image.Image:
    """Renders a crisp antialiased PlanB 'B' mark at 4x supersampling."""
    ss = 4
    hi = size * ss
    img = Image.new("RGBA", (hi, hi), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    if corner_radius > 0:
        draw.rounded_rectangle(
            [(0, 0), (hi - 1, hi - 1)],
            radius=corner_radius * ss,
            fill=background,
        )
    elif background[3] > 0:
        draw.rectangle([(0, 0), (hi - 1, hi - 1)], fill=background)

    font_size = max(12, int(round(hi * glyph_scale)))
    font = ImageFont.truetype(str(FONT_PATH), font_size)
    bbox = draw.textbbox((0, 0), "B", font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    x = (hi - tw) / 2 - bbox[0]
    y = (hi - th) / 2 - bbox[1]
    draw.text((x, y), "B", fill=(*WHITE, 255), font=font)

    return img.resize((size, size), Image.Resampling.LANCZOS)


def generate_ios_icons() -> None:
    appicon_dir = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    ios_specs = [
        ("Icon-App-20x20@1x.png", 20),
        ("Icon-App-20x20@2x.png", 40),
        ("Icon-App-20x20@3x.png", 60),
        ("Icon-App-29x29@1x.png", 29),
        ("Icon-App-29x29@2x.png", 58),
        ("Icon-App-29x29@3x.png", 87),
        ("Icon-App-40x40@1x.png", 40),
        ("Icon-App-40x40@2x.png", 80),
        ("Icon-App-40x40@3x.png", 120),
        ("Icon-App-60x60@2x.png", 120),
        ("Icon-App-60x60@3x.png", 180),
        ("Icon-App-76x76@1x.png", 76),
        ("Icon-App-76x76@2x.png", 152),
        ("Icon-App-83.5x83.5@2x.png", 167),
        ("Icon-App-1024x1024@1x.png", 1024),
    ]
    for filename, px in ios_specs:
        # App Store Connect requires opaque RGB icons (no alpha channel).
        rgba = render_mark_rgba(px, background=(*BRAND_BLUE, 255), glyph_scale=0.60)
        rgb = rgba.convert("RGB")
        rgb.save(appicon_dir / filename, format="PNG", optimize=True)

    launch_dir = ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset"
    launch_specs = [
        ("LaunchImage.png", 96),
        ("LaunchImage@2x.png", 192),
        ("LaunchImage@3x.png", 288),
    ]
    for filename, px in launch_specs:
        emblem = render_mark_rgba(
            px,
            background=(*BRAND_BLUE, 255),
            corner_radius=max(12, int(round(px * 0.24))),
            glyph_scale=0.58,
        )
        emblem.save(launch_dir / filename, format="PNG", optimize=True)


def generate_android_icons() -> None:
    res_dir = ROOT / "android" / "app" / "src" / "main" / "res"

    legacy_specs = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, px in legacy_specs.items():
        target_dir = res_dir / folder
        target_dir.mkdir(parents=True, exist_ok=True)
        icon = render_mark_rgba(
            px,
            background=(*BRAND_BLUE, 255),
            corner_radius=max(8, int(round(px * 0.22))),
            glyph_scale=0.58,
        )
        icon.save(target_dir / "ic_launcher.png", format="PNG", optimize=True)

    # Adaptive icon foreground layers (108dp canvas with safe 66dp inner zone).
    adaptive_specs = {
        "mipmap-mdpi": 108,
        "mipmap-hdpi": 162,
        "mipmap-xhdpi": 216,
        "mipmap-xxhdpi": 324,
        "mipmap-xxxhdpi": 432,
    }
    for folder, px in adaptive_specs.items():
        target_dir = res_dir / folder
        target_dir.mkdir(parents=True, exist_ok=True)
        fg = render_mark_rgba(
            px,
            background=(0, 0, 0, 0),
            glyph_scale=0.38,
        )
        fg.save(target_dir / "ic_launcher_foreground.png", format="PNG", optimize=True)

    # Splash emblem for pre-Android 12 launch_background and Android 12+ SplashScreen.
    splash_dir = res_dir / "drawable-nodpi"
    splash_dir.mkdir(parents=True, exist_ok=True)
    splash_emblem = render_mark_rgba(
        288,
        background=(*BRAND_BLUE, 255),
        corner_radius=68,
        glyph_scale=0.56,
    )
    splash_emblem.save(splash_dir / "launch_logo.png", format="PNG", optimize=True)


def main() -> None:
    if not FONT_PATH.exists():
        raise FileNotFoundError(f"Montserrat Bold font not found at {FONT_PATH}")
    generate_ios_icons()
    generate_android_icons()
    print("Generated PlanB iOS & Android app icons and splash logos successfully.")


if __name__ == "__main__":
    main()
