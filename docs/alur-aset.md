# Alur aset: materi, logo, dan validasi

Aplikasi tidak membaca PPTX, DOCX, atau PDF saat berjalan. Materi dikonversi lebih dulu
menjadi gambar PNG per halaman dan didaftarkan lewat manifest JSON, sehingga pembaca halaman
bekerja luring, cepat, dan sama untuk PPT maupun LKM.

## Menambah materi: tempat menaruh berkas

Prasyarat di komputer pengembang: Python 3, LibreOffice (`soffice`, untuk PPTX/DOCX/ODP/ODT),
dan Poppler (`pdftoppm`). Dart dipakai untuk validasi otomatis setelah konversi.

| Materi | Letakkan berkas di | Format sumber |
|---|---|---|
| PPT (sama untuk murid dan guru) | `materials_src/ppt/` | `.pptx`, `.ppt`, `.odp`, `.pdf` |
| LKM versi murid | `materials_src/lkm/student/` | `.pdf` (disarankan), `.docx`, `.doc`, `.odt`, `.pptx` |
| LKM versi guru (dengan kunci jawaban dan pembahasan) | `materials_src/lkm/teacher/` | sama |
| LKPD lama (kompatibilitas) | `materials_src/lkpd/` | dianggap **versi murid** saja |

**Aturan pasangan LKM:** berkas murid dan guru yang **bernama sama** (tanpa ekstensi) dianggap satu
LKM dengan dua varian, mis. `materials_src/lkm/student/gelombang-bunyi.pdf` dan
`materials_src/lkm/teacher/gelombang-bunyi.pdf`. Bila hanya salah satu varian ada, skrip memberi
peringatan, dan aplikasi menampilkan "Versi guru belum tersedia." (atau "Versi murid belum
tersedia.") pada peran yang bersangkutan; varian lain tidak pernah dipakai sebagai pengganti.

1. Letakkan berkas sumber sesuai tabel.
2. (Opsional) Tambahkan berkas pendamping bernama sama berakhiran `.meta.json` untuk judul dan
   deskripsi, mis. `materials_src/lkm/student/gelombang-bunyi.meta.json`:

   ```json
   { "title": "LKM Gelombang Bunyi", "description": "Lembar kegiatan gelombang bunyi." }
   ```

   Judul dan deskripsi diambil dari berkas murid, lalu guru bila murid tidak punya. Tanpa berkas
   ini judul diambil dari nama berkas.
3. Jalankan dari akar proyek:

   ```bash
   python3 tool/prepare_materials.py
   ```

   Opsi: `--width 1600` (lebar piksel tiap halaman, minimal 400), `--root <folder>`,
   `--no-validate` (lewati validasi).
4. Jalankan ulang aplikasi (`flutter run`); hot reload tidak memuat aset baru.

Yang dilakukan skrip:

- Mengonversi sumber ke PDF dengan LibreOffice tanpa antarmuka (profil sementara; PDF dipakai apa
  adanya), lalu merender tiap halaman dengan `pdftoppm`:
  - PPT: `assets/materials/ppt/<id>/slide-001.png`
  - LKM: `assets/materials/lkm/<id>/student/page-001.png` dan `.../teacher/page-001.png`

  `id` berasal dari nama berkas (huruf kecil, tanda hubung).
- Menulis ulang `assets/materials/ppt/manifest.json` (skema 1) dan
  `assets/materials/lkm/manifest.json` (skema 2), termasuk `pageCount` dan `aspectRatio` tiap
  varian dari halaman pertamanya. Manifest `assets/materials/lkpd/manifest.json` lama tidak ditulis
  ulang.
- Menghapus folder materi (dan varian) yang sumbernya sudah tidak ada.
- Memperbarui baris folder materi di `pubspec.yaml` (tepat di bawah entri manifest LKPD), satu
  baris per folder varian.
- Menjalankan `dart run tool/validate_assets.dart`; bila gagal, skrip keluar dengan kode 1.

Skrip bersifat idempoten: menjalankannya lagi tanpa perubahan sumber menghasilkan aset yang
sama byte demi byte (diuji pada PDF sintetis). Skrip tidak membuat konten; tanpa berkas sumber
manifest tetap kosong dan aplikasi menampilkan "Materi belum tersedia".

### Skema manifest PPT (skema 1)

```json
{
  "schemaVersion": 1,
  "type": "ppt",
  "items": [
    {
      "id": "gelombang-bunyi",
      "title": "Gelombang Bunyi",
      "description": "Pengantar sifat gelombang bunyi.",
      "pageCount": 12,
      "aspectRatio": 1.7778,
      "pages": ["assets/materials/ppt/gelombang-bunyi/slide-001.png"]
    }
  ]
}
```

### Skema manifest LKM (skema 2)

```json
{
  "schemaVersion": 2,
  "type": "lkm",
  "items": [
    {
      "id": "gelombang-bunyi",
      "title": "LKM Gelombang Bunyi",
      "description": "Lembar kegiatan gelombang bunyi.",
      "variants": {
        "student": {
          "pageCount": 4,
          "aspectRatio": 0.7498,
          "pages": ["assets/materials/lkm/gelombang-bunyi/student/page-001.png"]
        },
        "teacher": {
          "pageCount": 5,
          "aspectRatio": 0.7498,
          "pages": ["assets/materials/lkm/gelombang-bunyi/teacher/page-001.png"]
        }
      }
    }
  ]
}
```

Aturan validasi (PPT dan LKM): `type` sesuai jenis; `id` unik dan `title` wajib; setiap halaman
harus ada di bundel; `pageCount` (opsional) harus sama dengan jumlah `pages`; `aspectRatio`
(opsional) bilangan positif; `thumbnail` (opsional) harus aset yang ada. Khusus LKM skema 2:
`variants` wajib dan minimal satu dari `student`/`teacher`; kunci lain ditolak; `pages` di tingkat
item ditolak (harus di dalam varian); tiap varian divalidasi sendiri-sendiri. Halaman yang hilang
saat aplikasi berjalan ditampilkan sebagai panel galat di halaman tersebut tanpa menutup pembaca.

### Kompatibilitas LKPD (skema 1)

Manifest lama `assets/materials/lkpd/manifest.json` (`"type": "lkpd"`, `pages` di tingkat item)
tetap terbaca: setiap itemnya dianggap **varian murid saja** (isi LKPD lama tidak dianggap kunci
guru). Repositori menggabungkan manifest kanonik `lkm` dengan `lkpd` lama; bila id sama, manifest
`lkm` yang dipakai. Folder dan manifest `lkpd` lama tidak dihapus.

Saat ini ketiga manifest berisi `"items": []` karena belum ada berkas sumber.

**Batasan keamanan:** karena aplikasi luring, halaman LKM guru ikut terbundel dalam APK. Aplikasi
tidak pernah menampilkannya kepada murid, tetapi berkas dapat diekstrak dari APK. Jangan menaruh
materi guru yang harus benar-benar rahasia di aset aplikasi ini.

## Logo

- Logo asli disimpan tanpa perubahan di `assets/images/logo.png` (1491×1055) dan
  `assets/images/logo-unesa.png` (1254×1254).
- Aplikasi memakai turunan berukuran tampilan di `assets/brand/` (varian resolusi 1×, 2×, 3×,
  4×; tinggi dasar 112 px untuk logo VISWA dan 96 px untuk logo UNESA). Alasannya: pada uji
  emulator, mendekode PNG ukuran penuh membuat slot logo kosong selama splash dan saat Beranda
  pertama tampil. Turunan kecil ditambah pramuat saat splash menghilangkan masalah itu.
- Hanya `assets/brand/` yang didaftarkan di `pubspec.yaml`, jadi berkas asli tidak ikut
  dibundel dua kali.
- Bila logo asli berubah, buat ulang turunannya:

  ```bash
  python3 tool/make_brand_assets.py
  ```

  Skrip memakai Pillow dan menskala dengan alpha terpremultiplikasi agar tepi transparan tidak
  bergaris gelap.
- Bila aset logo hilang, aplikasi menampilkan teks cadangan ("VISWA" / "UNESA") dan tetap
  berjalan.

## Avatar peran

- Layar sambutan memakai avatar guru dan murid di kartu peran, bukan ilustrasi ikon. Berkas asli
  disimpan di `assets/images/guru-viswa.png` dan `assets/images/murid-viswa.png` (1310×1200, PNG
  transparan) dan tidak dibundel.
- Aplikasi memakai turunan persegi di `assets/brand/` (`avatar-guru.png`, `avatar-murid.png`;
  varian 1×–4×, dasar 112 px) yang dibuat dengan `python3 tool/make_brand_assets.py --only avatars`.
  Skrip butuh Pillow, numpy, dan scipy.
- Skrip juga memperbaiki berkas asli: alpha bagian dalam yang tertahan di 252–253 dibuat penuh
  (255), derau alpha di bawah 8 dibuang, dan bintik terpisah yang luasnya di bawah 1% komponen
  terbesar dihapus (ada 18 bintik merah pada avatar guru). Bingkai potongan per avatar ada di
  `AVATARS` pada skrip.
- Bila avatar gagal dimuat, kartu menampilkan ikon cadangan dan tetap bisa dipilih.

## Ikon aplikasi

Ikon peluncur semua platform (termasuk splash sistem Android 12+ yang memakai ikon adaptive) dibuat dari logo asli `assets/images/logo.png` (bukan ikon bawaan
Flutter). Skrip memangkas tepi transparan logo, membuang bintik berpiksel hampir transparan
(alfa di bawah 40), lalu menempatkan logo lengkap (lambang gelombang dan tulisan "VisWa") di
atas latar putih, sama dengan latar aplikasi.

```bash
python3 tool/make_app_icons.py
```

| Platform | Berkas | Bentuk |
|---|---|---|
| Android | `res/mipmap-*/ic_launcher.png` | persegi membulat, untuk Android 7.x |
| Android 8+ | `res/mipmap-*/ic_launcher_foreground.png` + `mipmap-anydpi-v26/ic_launcher.xml` + `values/ic_launcher_background.xml` | adaptive icon, logo transparan di atas warna `#FFFFFF`, dibatasi zona aman 66 dp |
| iOS | `AppIcon.appiconset/*.png` | persegi penuh tanpa kanal alfa (syarat App Store); sistem yang membulatkan |
| macOS | `AppIcon.appiconset/app_icon_*.png` | persegi membulat 80% kanvas, sudut transparan |
| Web | `web/favicon.png`, `web/icons/Icon-*.png` | `Icon-maskable-*` memakai zona aman 80% |
| Windows | `windows/runner/resources/app_icon.ico` | tujuh ukuran 16 sampai 256 px |

Ukuran iOS dan macOS dibaca dari `Contents.json` masing-masing katalog, jadi menambah ukuran di
katalog cukup diikuti dengan menjalankan ulang skrip. Linux tidak punya ikon di template
Flutter sehingga tidak diubah. Ikon monokrom untuk tema ikon Android 13+ belum dibuat; logo
berwarna biru bertingkat tidak cocok dijadikan siluet datar tanpa desain khusus.

Menjalankan `flutter create .` akan menimpa ikon ini dengan ikon bawaan Flutter; jalankan ulang
skrip sesudahnya.

## Validasi aset

```bash
dart run tool/validate_assets.dart
```

Memeriksa logo sumber dan turunan, font, manifest PPT, LKM, dan LKPD lama (bila ada) beserta setiap halaman semua varian (melaporkan varian murid/guru yang belum ada sebagai peringatan),
manifest soal, setiap bank soal (skema, id, jumlah soal, kunci jawaban, gambar soal), serta
bahwa semua berkas tersebut dideklarasikan di `pubspec.yaml`. Berkas bank yang tidak terdaftar
di manifest dilaporkan sebagai peringatan. Kode keluar 0 bila valid, 1 bila ada galat.
