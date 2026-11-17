import argparse
import json
import re
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

KINDS = {
    "ppt": {"prefix": "slide", "sources": {".pptx", ".ppt", ".odp", ".pdf"}, "ratio": 16 / 9},
    "lkpd": {"prefix": "page", "sources": {".pdf", ".docx", ".doc", ".odt", ".pptx"}, "ratio": 3 / 4},
}
OFFICE_FORMATS = {".pptx", ".ppt", ".odp", ".docx", ".doc", ".odt"}
ASSET_LINE = re.compile(r"^ {4}- assets/materials/(ppt|lkpd)/[^/\s]+/\s*$")


class PrepareError(Exception):
    pass


def require_tool(name, hint):
    if shutil.which(name) is None:
        raise PrepareError(f"Perangkat '{name}' tidak ditemukan. {hint}")


def slugify(name):
    slug = re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")
    if not slug:
        raise PrepareError(f"Nama berkas tidak dapat dijadikan id: {name!r}")
    return slug


def read_meta(source):
    meta_path = source.with_suffix(".meta.json")
    if not meta_path.exists():
        return {}
    try:
        data = json.loads(meta_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as error:
        raise PrepareError(f"{meta_path}: JSON tidak valid ({error})")
    if not isinstance(data, dict):
        raise PrepareError(f"{meta_path}: akar JSON harus berupa objek")
    return data


def png_size(path):
    with path.open("rb") as handle:
        header = handle.read(24)
    if header[:8] != b"\x89PNG\r\n\x1a\n":
        raise PrepareError(f"{path} bukan berkas PNG yang valid")
    return struct.unpack(">II", header[16:24])


def to_pdf(source, workdir):
    if source.suffix.lower() == ".pdf":
        return source
    require_tool("soffice", "Pasang LibreOffice agar PPTX/DOCX dapat dikonversi ke PDF.")
    profile = workdir / "lo-profile"
    result = subprocess.run(
        [
            "soffice",
            f"-env:UserInstallation={profile.as_uri()}",
            "--headless",
            "--convert-to",
            "pdf",
            "--outdir",
            str(workdir),
            str(source),
        ],
        capture_output=True,
        text=True,
        timeout=600,
    )
    produced = workdir / f"{source.stem}.pdf"
    if result.returncode != 0 or not produced.exists():
        raise PrepareError(f"Konversi {source.name} ke PDF gagal: {result.stderr.strip() or result.stdout.strip()}")
    return produced


def render_pages(pdf, out_dir, prefix, width):
    require_tool("pdftoppm", "Pasang poppler-utils agar PDF dapat dijadikan gambar.")
    out_dir.mkdir(parents=True, exist_ok=True)
    result = subprocess.run(
        ["pdftoppm", "-png", "-scale-to-x", str(width), "-scale-to-y", "-1", str(pdf), str(out_dir / prefix)],
        capture_output=True,
        text=True,
        timeout=600,
    )
    if result.returncode != 0:
        raise PrepareError(f"pdftoppm gagal untuk {pdf.name}: {result.stderr.strip()}")
    rendered = sorted(out_dir.glob(f"{prefix}-*.png"), key=lambda p: int(p.stem.rsplit("-", 1)[1]))
    if not rendered:
        raise PrepareError(f"{pdf.name} tidak menghasilkan halaman")
    names = []
    for index, path in enumerate(rendered, start=1):
        target = out_dir / f"{prefix}-{index:03d}.png"
        if path != target:
            path.rename(target)
        names.append(target.name)
    return names


def build_item(kind, source, root, width, workdir):
    config = KINDS[kind]
    item_id = slugify(source.stem)
    meta = read_meta(source)
    out_dir = root / "assets" / "materials" / kind / item_id
    if out_dir.exists():
        shutil.rmtree(out_dir)
    pdf = to_pdf(source, workdir)
    names = render_pages(pdf, out_dir, config["prefix"], width)
    first_width, first_height = png_size(out_dir / names[0])
    title = meta.get("title") or source.stem.replace("-", " ").replace("_", " ").strip().title()
    base = f"assets/materials/{kind}/{item_id}"
    return {
        "id": item_id,
        "title": title,
        "description": meta.get("description", ""),
        "pageCount": len(names),
        "aspectRatio": round(first_width / first_height, 4),
        "pages": [f"{base}/{name}" for name in names],
    }


def write_manifest(kind, items, root):
    manifest = {"schemaVersion": 1, "type": kind, "items": items}
    path = root / "assets" / "materials" / kind / "manifest.json"
    path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def update_pubspec(root, ids_by_kind):
    path = root / "pubspec.yaml"
    lines = [line for line in path.read_text(encoding="utf-8").split("\n") if not ASSET_LINE.match(line)]
    anchor = None
    for index, line in enumerate(lines):
        if line.strip() == "- assets/materials/lkpd/manifest.json":
            anchor = index
    if anchor is None:
        raise PrepareError("pubspec.yaml tidak memuat entri assets/materials/lkpd/manifest.json")
    added = [
        f"    - assets/materials/{kind}/{item_id}/"
        for kind in ("ppt", "lkpd")
        for item_id in ids_by_kind.get(kind, [])
    ]
    lines[anchor + 1 : anchor + 1] = added
    path.write_text("\n".join(lines), encoding="utf-8")


def remove_stale(root, ids_by_kind):
    for kind in KINDS:
        base = root / "assets" / "materials" / kind
        keep = set(ids_by_kind.get(kind, []))
        for child in base.iterdir():
            if child.is_dir() and child.name not in keep:
                shutil.rmtree(child)


def collect_sources(root, kind):
    directory = root / "materials_src" / kind
    if not directory.is_dir():
        return []
    allowed = KINDS[kind]["sources"]
    return sorted(
        (p for p in directory.iterdir() if p.is_file() and p.suffix.lower() in allowed and not p.name.startswith(".")),
        key=lambda p: p.name.lower(),
    )


def main():
    parser = argparse.ArgumentParser(description="Siapkan materi PPT dan LKPD menjadi gambar halaman untuk aplikasi VISWA.")
    parser.add_argument("--root", default=".", help="akar proyek (berisi pubspec.yaml)")
    parser.add_argument("--width", type=int, default=1600, help="lebar piksel setiap halaman")
    parser.add_argument("--no-validate", action="store_true", help="lewati validasi aset setelah konversi")
    args = parser.parse_args()

    root = Path(args.root).resolve()
    if not (root / "pubspec.yaml").exists():
        raise PrepareError(f"{root} bukan akar proyek Flutter (pubspec.yaml tidak ada)")
    if args.width < 400:
        raise PrepareError("--width minimal 400")

    ids_by_kind = {}
    seen = set()
    with tempfile.TemporaryDirectory(prefix="viswa-materials-") as tmp:
        workdir = Path(tmp)
        for kind in KINDS:
            items = []
            for source in collect_sources(root, kind):
                item_id = slugify(source.stem)
                if (kind, item_id) in seen:
                    raise PrepareError(f"Id ganda pada {kind}: {item_id}")
                seen.add((kind, item_id))
                print(f"[{kind}] {source.name} -> {item_id}")
                items.append(build_item(kind, source, root, args.width, workdir))
            write_manifest(kind, items, root)
            ids_by_kind[kind] = [item["id"] for item in items]
            print(f"[{kind}] {len(items)} materi ditulis ke manifest")

    remove_stale(root, ids_by_kind)
    update_pubspec(root, ids_by_kind)

    if not args.no_validate and shutil.which("dart"):
        result = subprocess.run(["dart", "run", "tool/validate_assets.dart"], cwd=root)
        if result.returncode != 0:
            raise PrepareError("Validasi aset gagal setelah konversi")


if __name__ == "__main__":
    try:
        main()
    except PrepareError as error:
        print(f"GAGAL: {error}", file=sys.stderr)
        sys.exit(1)
    except subprocess.TimeoutExpired as error:
        print(f"GAGAL: perintah melebihi batas waktu ({error.cmd[0]})", file=sys.stderr)
        sys.exit(1)
