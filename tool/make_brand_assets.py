import argparse
import sys
from pathlib import Path

from PIL import Image

LOGOS = {
    "logo.png": 112,
    "logo-unesa.png": 96,
}
SCALES = (1, 2, 3, 4)
AVATAR_SIZE = 112
AVATARS = {
    "guru-viswa.png": ("avatar-guru.png", (600, 520, 1150)),
    "murid-viswa.png": ("avatar-murid.png", (700, 540, 1150)),
}
ALPHA_FLOOR = 8
ALPHA_CEIL = 240
MIN_COMPONENT_SHARE = 0.01


class BrandError(Exception):
    pass


def variant_path(out_dir, name, scale):
    if scale == 1:
        return out_dir / name
    return out_dir / f"{scale}.0x" / name


def render(source, height):
    with Image.open(source) as image:
        image.load()
        rgba = image.convert("RGBA")
    if rgba.getchannel("A").getbbox() is None:
        raise BrandError(f"{source} sepenuhnya transparan")
    if height > rgba.height:
        raise BrandError(f"{source} terlalu kecil untuk tinggi {height} px (asli {rgba.height} px)")
    width = max(1, round(rgba.width * height / rgba.height))
    return rgba.convert("RGBa").resize((width, height), Image.Resampling.LANCZOS).convert("RGBA")


def clean_alpha(rgba):
    try:
        import numpy
        from scipy import ndimage
    except ImportError as error:
        raise BrandError("Pembersihan avatar membutuhkan numpy dan scipy") from error
    pixels = numpy.array(rgba)
    alpha = pixels[..., 3].astype(numpy.float32)
    span = float(ALPHA_CEIL - ALPHA_FLOOR)
    alpha = (numpy.clip((alpha - ALPHA_FLOOR) / span, 0.0, 1.0) * 255.0).round().astype(numpy.uint8)
    labels, count = ndimage.label(alpha > 0, structure=numpy.ones((3, 3)))
    if count == 0:
        raise BrandError("Avatar sepenuhnya transparan setelah pembersihan")
    areas = ndimage.sum(numpy.ones_like(alpha), labels, range(1, count + 1))
    keep = numpy.zeros(count + 1, dtype=bool)
    keep[1:] = areas >= areas.max() * MIN_COMPONENT_SHARE
    alpha[~keep[labels]] = 0
    pixels[..., 3] = alpha
    return Image.fromarray(pixels, "RGBA")


def frame(rgba, focus):
    center_x, center_y, side = focus
    left = round(center_x - side / 2)
    top = round(center_y - side / 2)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.paste(rgba, (-left, -top))
    return canvas


def render_avatar(source, focus, size):
    with Image.open(source) as image:
        image.load()
        rgba = image.convert("RGBA")
    if focus[2] < size:
        raise BrandError(f"{source} terlalu kecil untuk avatar {size} px")
    framed = frame(clean_alpha(rgba), focus)
    return framed.convert("RGBa").resize((size, size), Image.Resampling.LANCZOS).convert("RGBA")


def build_logos(root, source_dir, out_dir):
    for name, base_height in LOGOS.items():
        source = source_dir / name
        if not source.exists():
            raise BrandError(f"Logo sumber tidak ditemukan: {source}")
        for scale in SCALES:
            target = variant_path(out_dir, name, scale)
            target.parent.mkdir(parents=True, exist_ok=True)
            image = render(source, base_height * scale)
            image.save(target, format="PNG", optimize=True)
            print(f"{target.relative_to(root)} {image.width}x{image.height}")


def build_avatars(root, source_dir, out_dir):
    for source_name, (name, focus) in AVATARS.items():
        source = source_dir / source_name
        if not source.exists():
            raise BrandError(f"Avatar sumber tidak ditemukan: {source}")
        for scale in SCALES:
            target = variant_path(out_dir, name, scale)
            target.parent.mkdir(parents=True, exist_ok=True)
            image = render_avatar(source, focus, AVATAR_SIZE * scale)
            image.save(target, format="PNG", optimize=True)
            print(f"{target.relative_to(root)} {image.width}x{image.height}")


def main():
    parser = argparse.ArgumentParser(description="Buat varian logo VISWA, logo UNESA, dan avatar peran berukuran tampilan (1x sampai 4x).")
    parser.add_argument("--root", default=".", help="akar proyek (berisi pubspec.yaml)")
    parser.add_argument("--only", choices=("all", "logos", "avatars"), default="all", help="bagian yang dibuat ulang")
    args = parser.parse_args()

    root = Path(args.root).resolve()
    source_dir = root / "assets" / "images"
    out_dir = root / "assets" / "brand"
    if args.only in ("all", "logos"):
        build_logos(root, source_dir, out_dir)
    if args.only in ("all", "avatars"):
        build_avatars(root, source_dir, out_dir)


if __name__ == "__main__":
    try:
        main()
    except BrandError as error:
        print(f"GAGAL: {error}", file=sys.stderr)
        sys.exit(1)
