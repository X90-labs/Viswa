# VISWA

Virtual Lab Gelombang Bunyi — aplikasi Flutter native untuk belajar gelombang bunyi, dikembangkan
untuk Universitas Negeri Surabaya. Seluruh simulasi digambar langsung dengan `CustomPainter`
dan berjalan sepenuhnya luring: tidak ada WebView, iframe, URL PhET, akun, server, maupun
penyimpanan jawaban. Aplikasi mengenal dua peran, Murid dan Guru, yang hanya disimpan di memori.

## Alur aplikasi

```text
Peluncuran → perkenalan merek (UNESA + VISWA) → Selamat Datang di VisWa!
           → pilih peran ─┬─ Murid → Beranda murid
                          └─ Guru  → kode akses guru → Beranda guru
```

Peran hanya hidup di memori; tidak ada akun. Ganti peran lewat ikon di Beranda.

## Isi aplikasi

| Tujuan | Murid | Guru |
|---|---|---|
| **Beranda** | hero "Mulai Eksperimen", pintasan lima mode lab, kartu Materi dan Bank Soal dengan jumlah nyata dari manifest, lencana Mode Murid | sama, dengan lencana Mode Guru |
| **Virtual Lab** | Lima mode: Intro, Measure, Two Sources, Reflection, Air Pressure. Mulai/Jeda/Reset/Langkah T/4, kecepatan 0,25×/0,5×/1×, nilai Diatur/Dihitung/Teramati, panel bantuan, suara sinus opsional | sama |
| **Materi** | PPT dan **LKM versi murid** dari gambar halaman lokal: geser, zoom 1–4×, ikhtisar halaman | PPT dan **LKM versi guru**; "Versi guru belum tersedia." bila belum ada |
| **Bank Soal** | kuis berwaktu (bawaan 20 detik per soal): pilih → kirim → lanjut; tanpa umpan balik benar/salah sampai selesai; hasil (nilai, benar, salah, tidak dijawab); tinjauan jawaban dengan pembahasan | penampil soal: kunci jawaban dan pembahasan langsung, navigasi soal, tanpa skor |
| **Suara** | efek suara antarmuka (perkenalan, ketuk, pilih peran, selesai, waktu habis, benar/salah pada tinjauan) dengan tombol suara | sama |

Status konten saat ini:

- **Materi PPT dan LKM belum ada.** Repositori tidak berisi berkas sumber, jadi manifest
  sengaja kosong dan aplikasi menampilkan "Materi belum tersedia". Taruh berkas PPT/PDF dan LKM
  (versi murid dan guru) sesuai [docs/alur-aset.md](docs/alur-aset.md), lalu jalankan
  `python3 tool/prepare_materials.py`.
- **34 soal di 4 bank adalah draf** yang disusun pengembang, bukan materi resmi. Soal wajib
  ditinjau guru sebelum dipakai di kelas. Skema ada di [docs/skema-soal.md](docs/skema-soal.md).

## Menjalankan

Prasyarat: Flutter 3.44 / Dart 3.12 (lihat `pubspec.yaml`), Android SDK untuk build Android.

```bash
flutter pub get
flutter run --dart-define=VISWA_TEACHER_ACCESS_CODE=<kode-guru-anda>
```

`VISWA_TEACHER_ACCESS_CODE` **tidak boleh di-commit** dan tidak ada nilai bawaan: tanpa nilai ini
akses guru gagal aman dengan pesan konfigurasi, sedangkan mode murid tetap berfungsi penuh. Kode
yang tertanam pada aplikasi luring hanyalah gerbang kelas, bukan autentikasi kuat; lihat
[docs/arsitektur.md](docs/arsitektur.md#kode-akses-guru).

## Pemeriksaan

```bash
flutter analyze lib test tool integration_test test_driver
flutter test
dart run tool/validate_assets.dart
```

Uji integrasi dan E2E Appium di emulator/perangkat Android dijelaskan di
[docs/pengujian.md](docs/pengujian.md).

Build APK:

```bash
flutter build apk --release --dart-define=VISWA_TEACHER_ACCESS_CODE=<kode-guru-anda>
```

`applicationId` masih `com.example.app` dan APK rilis masih ditandatangani dengan kunci debug
bawaan template. Keduanya harus diganti sebelum aplikasi didistribusikan; identitas aplikasi dan
kepemilikan kunci tanda tangan perlu dikonfirmasi pemilik proyek terlebih dahulu.

## Struktur

```
lib/
  app/                 ViswaApp, AppServices/AppScope, inisialisasi, shell 4 tujuan
  core/                token desain, jam (AppClock), efek suara, format angka, kelas jendela, validasi data, teks UI
  features/
    onboarding/        perkenalan merek (splash), layar sambutan, ilustrasi peran
    role/              peran, kode akses guru, layar akses guru
    home/              beranda
    virtual_lab/       domain, physics (Dart murni), engine, rendering, widgets
    materials/         manifest, repositori, daftar, detail, pembaca halaman
    question_bank/     model + parser, repositori, sesi kuis, layar murid dan guru
  shared/widgets/      latar organik, logo, kartu, banner, skeleton, state kosong/galat
assets/
  brand/               logo ukuran tampilan 1×–4× (dibuat dari assets/images)
  images/              logo asli VISWA dan UNESA (sumber, tidak diubah)
  fonts/               Plus Jakarta Sans (OFL)
  materials/ppt|lkm/   manifest + gambar halaman hasil konversi (lkm: varian student dan teacher)
  questions/           manifest + bank soal JSON
materials_src/ppt, lkm/student, lkm/teacher  tempat berkas PPTX/PDF/DOCX sumber
tool/                  prepare_materials.py, make_brand_assets.py, make_app_icons.py, validate_assets.dart
test/                  unit, rendering, widget
integration_test/      alur lengkap di perangkat
```

Penjelasan lebih lanjut:

- [docs/arsitektur.md](docs/arsitektur.md) — lapisan, peran, kuis dan timer, navigasi, siklus hidup simulasi, suara
- [docs/pengujian.md](docs/pengujian.md) — lapisan uji, perintah, E2E Appium, uji dengar manual
- [docs/viswa-implementation-audit.md](docs/viswa-implementation-audit.md) — audit dan hasil implementasi
- [docs/model-fisika.md](docs/model-fisika.md) — persamaan, asumsi, dan batasan tiap mode
- [docs/alur-aset.md](docs/alur-aset.md) — konversi PPT/LKM, logo, ikon aplikasi, validasi aset
- [docs/skema-soal.md](docs/skema-soal.md) — format JSON bank soal

## Lisensi pihak ketiga

- Plus Jakarta Sans — SIL Open Font License 1.1 (`assets/fonts/OFL.txt`).
- `flutter_soloud` — sintesis nada sinus untuk fitur suara.
