import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

BACKGROUND = (255, 255, 255, 255)
ALPHA_FLOOR = 40
SUPERSAMPLE = 4

FLAT_RATIO = 0.8
MASKABLE_RATIO = 0.62
ADAPTIVE_RATIO = 0.56
ROUNDED_RATIO = 0.8
ROUNDED_RADIUS = 0.2
MACOS_BODY = 0.8
MACOS_RADIUS = 0.2237
FAVICON_SIZE = 48

ANDROID_LEGACY = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
ANDROID_ADAPTIVE = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}
WEB_ANY = (192, 512)
WEB_MASKABLE = (192, 512)
WINDOWS_SIZES = (16, 24, 32, 48, 64, 128, 256)


class IconError(Exception):
    pass


def load_logo(source):
    if not source.exists():
        raise IconError(f"Logo sumber tidak ditemukan: {source}")
    with Image.open(source) as image:
        image.load()
        rgba = image.convert("RGBA")
    alpha = rgba.getchannel("A").point(lambda value: 0 if value < ALPHA_FLOOR else value)
    box = alpha.getbbox()
    if box is None:
        raise IconError(f"{source} sepenuhnya transparan")
    rgba.putalpha(alpha)
    return rgba.crop(box)


def fit(logo, size, ratio):
    limit = size * ratio
    scale = min(limit / logo.width, limit / logo.height)
    width = max(1, round(logo.width * scale))
    height = max(1, round(logo.height * scale))
    return logo.convert("RGBa").resize((width, height), Image.Resampling.LANCZOS).convert("RGBA")


def place(canvas, logo, ratio):
    scaled = fit(logo, canvas.width, ratio)
    x = (canvas.width - scaled.width) // 2
    y = (canvas.height - scaled.height) // 2
    canvas.alpha_composite(scaled, (x, y))
    return canvas


def rounded_mask(size, inset, radius):
    big = size * SUPERSAMPLE
    low = round(inset * SUPERSAMPLE)
    high = big - low - 1
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle((low, low, high, high), radius=radius * SUPERSAMPLE, fill=255)
    return mask.resize((size, size), Image.Resampling.LANCZOS)


def flat(logo, size, ratio):
    canvas = Image.new("RGBA", (size, size), BACKGROUND)
    return place(canvas, logo, ratio).convert("RGB")


def rounded(logo, size, ratio, body, radius):
    body_size = size * body
    tile = Image.new("RGBA", (size, size), BACKGROUND)
    place(tile, logo, ratio * body)
    tile.putalpha(rounded_mask(size, (size - body_size) / 2, body_size * radius))
    return tile


def transparent(logo, size, ratio):
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    return place(canvas, logo, ratio)


def catalog_sizes(contents):
    if not contents.exists():
        raise IconError(f"Katalog ikon tidak ditemukan: {contents}")
    data = json.loads(contents.read_text(encoding="utf-8"))
    sizes = {}
    for entry in data["images"]:
        name = entry.get("filename")
        if not name:
            continue
        side = round(float(entry["size"].split("x")[0]) * int(entry["scale"].rstrip("x")))
        if sizes.setdefault(name, side) != side:
            raise IconError(f"{name} dipakai untuk dua ukuran berbeda di {contents}")
    return sizes


def save_png(image, path, root):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, format="PNG", optimize=True)
    print(f"{path.relative_to(root)} {image.width}x{image.height}")


def make_android(logo, root):
    res = root / "android" / "app" / "src" / "main" / "res"
    if not res.exists():
        raise IconError(f"Folder resource Android tidak ditemukan: {res}")
    for density, size in ANDROID_LEGACY.items():
        save_png(rounded(logo, size, ROUNDED_RATIO, 1.0, ROUNDED_RADIUS), res / f"mipmap-{density}" / "ic_launcher.png", root)
    for density, size in ANDROID_ADAPTIVE.items():
        save_png(transparent(logo, size, ADAPTIVE_RATIO), res / f"mipmap-{density}" / "ic_launcher_foreground.png", root)


def make_ios(logo, root):
    catalog = root / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    for name, size in catalog_sizes(catalog / "Contents.json").items():
        save_png(flat(logo, size, FLAT_RATIO), catalog / name, root)


def make_macos(logo, root):
    catalog = root / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    for name, size in catalog_sizes(catalog / "Contents.json").items():
        save_png(rounded(logo, size, ROUNDED_RATIO, MACOS_BODY, MACOS_RADIUS), catalog / name, root)


def make_web(logo, root):
    web = root / "web"
    if not web.exists():
        raise IconError(f"Folder web tidak ditemukan: {web}")
    save_png(transparent(logo, FAVICON_SIZE, 1.0), web / "favicon.png", root)
    for size in WEB_ANY:
        save_png(flat(logo, size, FLAT_RATIO), web / "icons" / f"Icon-{size}.png", root)
    for size in WEB_MASKABLE:
        save_png(flat(logo, size, MASKABLE_RATIO), web / "icons" / f"Icon-maskable-{size}.png", root)


def make_windows(logo, root):
    resources = root / "windows" / "runner" / "resources"
    if not resources.exists():
        raise IconError(f"Folder resource Windows tidak ditemukan: {resources}")
    frames = [rounded(logo, size, ROUNDED_RATIO, 1.0, ROUNDED_RADIUS) for size in WINDOWS_SIZES]
    target = resources / "app_icon.ico"
    frames[-1].save(
        target,
        format="ICO",
        sizes=[(size, size) for size in WINDOWS_SIZES],
        append_images=frames[:-1],
    )
    print(f"{target.relative_to(root)} {','.join(str(size) for size in WINDOWS_SIZES)}")


def main():
    parser = argparse.ArgumentParser(description="Buat ikon aplikasi VISWA untuk Android, iOS, macOS, web, dan Windows dari logo sumber.")
    parser.add_argument("--root", default=".", help="akar proyek (berisi pubspec.yaml)")
    args = parser.parse_args()

    root = Path(args.root).resolve()
    logo = load_logo(root / "assets" / "images" / "logo.png")
    make_android(logo, root)
    make_ios(logo, root)
    make_macos(logo, root)
    make_web(logo, root)
    make_windows(logo, root)


if __name__ == "__main__":
    try:
        main()
    except IconError as error:
        print(f"GAGAL: {error}", file=sys.stderr)
        sys.exit(1)
