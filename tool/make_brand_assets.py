import argparse
import sys
from pathlib import Path

from PIL import Image

LOGOS = {
    "logo.png": 112,
    "logo-unesa.png": 96,
}
SCALES = (1, 2, 3, 4)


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


def main():
    parser = argparse.ArgumentParser(description="Buat varian logo VISWA dan UNESA berukuran tampilan (1x sampai 4x).")
    parser.add_argument("--root", default=".", help="akar proyek (berisi pubspec.yaml)")
    args = parser.parse_args()

    root = Path(args.root).resolve()
    source_dir = root / "assets" / "images"
    out_dir = root / "assets" / "brand"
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


if __name__ == "__main__":
    try:
        main()
    except BrandError as error:
        print(f"GAGAL: {error}", file=sys.stderr)
        sys.exit(1)
