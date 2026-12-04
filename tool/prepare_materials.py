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
    "ppt": {"prefix": "slide", "sources": {".pptx", ".ppt", ".odp", ".pdf"}},
    "lkm": {"prefix": "page", "sources": {".pdf", ".docx", ".doc", ".odt", ".pptx"}},
}
ROLES = ("student", "teacher")
OFFICE_FORMATS = {".pptx", ".ppt", ".odp", ".docx", ".doc", ".odt"}
ASSET_LINE = re.compile(r"^ {4}- assets/materials/(ppt|lkm|lkpd)/[^/\s]+/((student|teacher)/)?\s*$")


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


def describe(source):
    meta = read_meta(source)
    title = meta.get("title") or source.stem.replace("-", " ").replace("_", " ").strip().title()
    return title, meta.get("description", "")


def render_variant(kind, source, out_dir, width, workdir, root):
    config = KINDS[kind]
    if out_dir.exists():
        shutil.rmtree(out_dir)
    pdf = to_pdf(source, workdir)
    names = render_pages(pdf, out_dir, config["prefix"], width)
    first_width, first_height = png_size(out_dir / names[0])
    base = out_dir.relative_to(root).as_posix()
    return {
        "pageCount": len(names),
        "aspectRatio": round(first_width / first_height, 4),
        "pages": [f"{base}/{name}" for name in names],
    }


def build_ppt(source, root, width, workdir):
    item_id = slugify(source.stem)
    title, description = describe(source)
    out_dir = root / "assets" / "materials" / "ppt" / item_id
    variant = render_variant("ppt", source, out_dir, width, workdir, root)
    return {"id": item_id, "title": title, "description": description, **variant}


def build_lkm(item_id, sources, root, width, workdir):
    title = None
    description = ""
    variants = {}
    for role in ROLES:
        source = sources.get(role)
        if source is None:
            continue
        source_title, source_description = describe(source)
        title = title or source_title
        description = description or source_description
        out_dir = root / "assets" / "materials" / "lkm" / item_id / role
        variants[role] = render_variant("lkm", source, out_dir, width, workdir, root)
    return {"id": item_id, "title": title, "description": description, "variants": variants}


def write_manifest(kind, items, root):
    schema = 2 if kind == "lkm" else 1
    manifest = {"schemaVersion": schema, "type": kind, "items": items}
    path = root / "assets" / "materials" / kind / "manifest.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def asset_dirs(items_by_kind):
    dirs = []
    for item in items_by_kind.get("ppt", []):
        dirs.append(f"assets/materials/ppt/{item['id']}/")
    for item in items_by_kind.get("lkm", []):
        for role in ROLES:
            if role in item["variants"]:
                dirs.append(f"assets/materials/lkm/{item['id']}/{role}/")
    return dirs


def update_pubspec(root, items_by_kind):
    path = root / "pubspec.yaml"
    lines = [line for line in path.read_text(encoding="utf-8").split("\n") if not ASSET_LINE.match(line)]
    anchor = None
    for index, line in enumerate(lines):
        if line.strip() == "- assets/materials/lkpd/manifest.json":
            anchor = index
    if anchor is None:
        raise PrepareError("pubspec.yaml tidak memuat entri assets/materials/lkpd/manifest.json")
    added = [f"    - {directory}" for directory in asset_dirs(items_by_kind)]
    lines[anchor + 1 : anchor + 1] = added
    path.write_text("\n".join(lines), encoding="utf-8")


def remove_stale(root, items_by_kind):
    ppt_base = root / "assets" / "materials" / "ppt"
    keep_ppt = {item["id"] for item in items_by_kind.get("ppt", [])}
    if ppt_base.is_dir():
        for child in ppt_base.iterdir():
            if child.is_dir() and child.name not in keep_ppt:
                shutil.rmtree(child)
    lkm_base = root / "assets" / "materials" / "lkm"
    keep_lkm = {item["id"]: set(item["variants"]) for item in items_by_kind.get("lkm", [])}
    if lkm_base.is_dir():
        for child in lkm_base.iterdir():
            if not child.is_dir():
                continue
            if child.name not in keep_lkm:
                shutil.rmtree(child)
                continue
            for role_dir in child.iterdir():
                if role_dir.is_dir() and role_dir.name not in keep_lkm[child.name]:
                    shutil.rmtree(role_dir)


def list_sources(directory, allowed):
    if not directory.is_dir():
        return []
    return sorted(
        (p for p in directory.iterdir() if p.is_file() and p.suffix.lower() in allowed and not p.name.startswith(".")),
        key=lambda p: p.name.lower(),
    )


def collect_ppt(root):
    return list_sources(root / "materials_src" / "ppt", KINDS["ppt"]["sources"])


def collect_lkm(root):
    allowed = KINDS["lkm"]["sources"]
    folders = {
        "student": [root / "materials_src" / "lkm" / "student", root / "materials_src" / "lkpd"],
        "teacher": [root / "materials_src" / "lkm" / "teacher"],
    }
    grouped = {}
    for role, directories in folders.items():
        for directory in directories:
            for source in list_sources(directory, allowed):
                item_id = slugify(source.stem)
                slot = grouped.setdefault(item_id, {})
                if role in slot:
                    raise PrepareError(f"Id ganda pada lkm/{role}: {item_id} ({slot[role].name} dan {source.name})")
                slot[role] = source
    return dict(sorted(grouped.items()))


def main():
    parser = argparse.ArgumentParser(description="Siapkan materi PPT dan LKM (versi murid dan guru) menjadi gambar halaman untuk aplikasi VISWA.")
    parser.add_argument("--root", default=".", help="akar proyek (berisi pubspec.yaml)")
    parser.add_argument("--width", type=int, default=1600, help="lebar piksel setiap halaman")
    parser.add_argument("--no-validate", action="store_true", help="lewati validasi aset setelah konversi")
    args = parser.parse_args()

    root = Path(args.root).resolve()
    if not (root / "pubspec.yaml").exists():
        raise PrepareError(f"{root} bukan akar proyek Flutter (pubspec.yaml tidak ada)")
    if args.width < 400:
        raise PrepareError("--width minimal 400")

    items_by_kind = {"ppt": [], "lkm": []}
    seen = set()
    with tempfile.TemporaryDirectory(prefix="viswa-materials-") as tmp:
        workdir = Path(tmp)
        for source in collect_ppt(root):
            item_id = slugify(source.stem)
            if item_id in seen:
                raise PrepareError(f"Id ganda pada ppt: {item_id}")
            seen.add(item_id)
            print(f"[ppt] {source.name} -> {item_id}")
            items_by_kind["ppt"].append(build_ppt(source, root, args.width, workdir))
        for item_id, sources in collect_lkm(root).items():
            roles = "+".join(role for role in ROLES if role in sources)
            print(f"[lkm] {item_id}: {roles}")
            for role in ROLES:
                if role not in sources:
                    print(f"[lkm] PERINGATAN {item_id}: versi {role} belum ada; aplikasi menampilkan pesan 'belum tersedia'")
            items_by_kind["lkm"].append(build_lkm(item_id, sources, root, args.width, workdir))
        for kind, items in items_by_kind.items():
            write_manifest(kind, items, root)
            print(f"[{kind}] {len(items)} materi ditulis ke manifest")

    remove_stale(root, items_by_kind)
    update_pubspec(root, items_by_kind)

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
