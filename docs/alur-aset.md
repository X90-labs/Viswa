# Alur aset: materi, logo, dan validasi

Aplikasi tidak membaca PPTX, DOCX, atau PDF saat berjalan. Materi dikonversi lebih dulu
menjadi gambar PNG per halaman dan didaftarkan lewat manifest JSON, sehingga pembaca halaman
bekerja luring, cepat, dan sama untuk PPT maupun LKPD.

## Menambah materi PPT dan LKPD

Prasyarat di komputer pengembang: Python 3, LibreOffice (`soffice`, untuk PPTX/DOCX/ODP/ODT),
dan Poppler (`pdftoppm`). Dart dipakai untuk validasi otomatis setelah konversi.

1. Letakkan berkas sumber:
   - PPT: `materials_src/ppt/` — `.pptx`, `.ppt`, `.odp`, atau `.pdf`.
   - LKPD: `materials_src/lkpd/` — `.pdf`, `.docx`, `.doc`, `.odt`, atau `.pptx`.
2. (Opsional) Tambahkan berkas pendamping bernama sama berakhiran `.meta.json` untuk judul dan
   deskripsi, misalnya `materials_src/ppt/gelombang-bunyi.meta.json`:

   ```json
   { "title": "Gelombang Bunyi", "description": "Pengantar sifat gelombang bunyi." }
   ```

   Tanpa berkas ini judul diambil dari nama berkas.
3. Jalankan dari akar proyek:

   ```bash
   python3 tool/prepare_materials.py
   ```

   Opsi: `--width 1600` (lebar piksel tiap halaman, minimal 400), `--root <folder>`,
   `--no-validate` (lewati validasi).
4. Jalankan ulang aplikasi (`flutter run`); hot reload tidak memuat aset baru.

Yang dilakukan skrip:

- Mengonversi sumber ke PDF dengan LibreOffice tanpa antarmuka (profil sementara), lalu
  merender tiap halaman dengan `pdftoppm` ke `assets/materials/<ppt|lkpd>/<id>/slide-001.png`
  (PPT) atau `page-001.png` (LKPD). `id` berasal dari nama berkas (huruf kecil, tanda hubung).
- Menulis ulang `assets/materials/<ppt|lkpd>/manifest.json`, termasuk `pageCount` dan
  `aspectRatio` dari halaman pertama.
- Menghapus folder materi yang sumbernya sudah tidak ada.
- Memperbarui baris folder materi di `pubspec.yaml` (tepat di bawah entri manifest LKPD).
- Menjalankan `dart run tool/validate_assets.dart`; bila gagal, skrip keluar dengan kode 1.

Skrip bersifat idempoten: menjalankannya lagi tanpa perubahan sumber menghasilkan aset yang
sama.

### Skema manifest materi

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
      "pages": [
        "assets/materials/ppt/gelombang-bunyi/slide-001.png"
      ]
    }
  ]
}
```

Aturan validasi: `schemaVersion` harus 1; `type` harus `ppt` atau `lkpd` sesuai folder; `id`
unik dan `title` wajib; `pages` minimal satu dan setiap halaman harus ada di bundel;
`pageCount` (opsional) harus sama dengan jumlah `pages`; `aspectRatio` (opsional) bilangan
positif; `thumbnail` (opsional) harus aset yang ada. Halaman yang hilang saat aplikasi berjalan
ditampilkan sebagai panel galat di halaman tersebut tanpa menutup pembaca.

Saat ini kedua manifest berisi `"items": []` karena belum ada berkas sumber; aplikasi
menampilkan "Materi belum tersedia".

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

## Ikon aplikasi

Ikon peluncur semua platform dibuat dari logo asli `assets/images/logo.png` (bukan ikon bawaan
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

Memeriksa logo sumber dan turunan, font, kedua manifest materi beserta setiap halamannya,
manifest soal, setiap bank soal (skema, id, jumlah soal, kunci jawaban, gambar soal), serta
bahwa semua berkas tersebut dideklarasikan di `pubspec.yaml`. Berkas bank yang tidak terdaftar
di manifest dilaporkan sebagai peringatan. Kode keluar 0 bila valid, 1 bila ada galat.
