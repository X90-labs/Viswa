# VISWA

Virtual Lab Gelombang Bunyi — aplikasi Flutter native untuk belajar gelombang bunyi, dikembangkan
untuk Universitas Negeri Surabaya. Seluruh simulasi digambar langsung dengan `CustomPainter`
dan berjalan sepenuhnya luring: tidak ada WebView, iframe, URL PhET, akun, server, maupun
penyimpanan jawaban.

## Isi aplikasi

| Tujuan | Isi |
|---|---|
| **Beranda** | Hero "Mulai Eksperimen", pintasan lima mode lab, kartu Materi dan Bank Soal dengan jumlah nyata dari manifest, logo UNESA dan VISWA berdampingan di header. |
| **Virtual Lab** | Lima mode: Intro, Measure, Two Sources, Reflection, Air Pressure. Mulai/Jeda/Reset/Langkah T/4, kecepatan 0,25×/0,5×/1×, lencana perlambatan ×1000, nilai Diatur/Dihitung/Teramati, panel bantuan dengan persamaan dan Batasan Model, suara sinus opsional. |
| **Materi** | Pembaca PPT dan LKPD dari gambar halaman lokal: geser halaman, zoom 1–4× (ketuk ganda 2,5×), ikhtisar halaman, indikator halaman, kontrol yang menyembunyikan diri di lanskap. |
| **Bank Soal** | Bank soal pilihan ganda dari JSON berversi, validasi data, Periksa Jawaban, umpan balik + penjelasan, navigasi soal. Tanpa skor dan tanpa persistensi. |

Status konten saat ini:

- **Materi PPT dan LKPD belum ada.** Repositori tidak berisi berkas sumber, jadi manifest
  sengaja kosong dan aplikasi menampilkan "Materi belum tersedia". Cara menambah materi ada di
  [docs/alur-aset.md](docs/alur-aset.md).
- **34 soal di 4 bank adalah draf** yang disusun pengembang, bukan materi resmi. Soal wajib
  ditinjau guru sebelum dipakai di kelas. Skema ada di [docs/skema-soal.md](docs/skema-soal.md).

## Menjalankan

Prasyarat: Flutter 3.44 / Dart 3.12 (lihat `pubspec.yaml`), Android SDK untuk build Android.

```bash
flutter pub get
flutter run
```

## Pemeriksaan

```bash
flutter analyze lib test tool integration_test test_driver
flutter test
dart run tool/validate_assets.dart
```

Uji integrasi di emulator/perangkat Android (menyimpan tangkapan layar ke `build/screenshots`
atau folder pada `VISWA_SCREENSHOT_DIR`):

```bash
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_flow_test.dart -d <id-perangkat> \
  --dart-define=VISWA_IT_SCREENSHOTS=true
```

- `app_flow_test.dart` — splash, Beranda, kelima mode Lab (Mulai/Jeda, ganti mode, kembali ke
  Lab), Materi, menjawab satu soal, kembali ke Beranda.
- `materials_flow_test.dart` — bila manifest kosong memeriksa "Materi belum tersedia"; bila
  ada materi, membuka PPT (detail → Buka) dan LKPD, berpindah halaman dengan tombol dan geser,
  zoom ketuk ganda dan setel ulang, lalu melompat lewat ikhtisar halaman.

Tambahkan `--dart-define=VISWA_IT_AUDIO=true` untuk ikut menguji tombol suara. Langkah ini
benar-benar memutar nada pada perangkat, jadi hanya aktifkan bila memang diinginkan.

Build APK:

```bash
flutter build apk --release
```

`applicationId` masih `com.example.app` dan APK rilis masih ditandatangani dengan kunci debug
bawaan template. Keduanya harus diganti sebelum aplikasi didistribusikan.

## Struktur

```
lib/
  app/                 ViswaApp, AppServices/AppScope, inisialisasi, shell 4 tujuan
  core/                token desain, format angka Indonesia, kelas jendela, validasi data, teks UI
  features/
    onboarding/        splash
    home/              beranda
    virtual_lab/       domain, physics (Dart murni), engine, rendering, widgets
    materials/         manifest, repositori, daftar, detail, pembaca halaman
    question_bank/     model + parser, repositori, sesi soal, layar
  shared/widgets/      latar organik, logo, kartu, banner, skeleton, state kosong/galat
assets/
  brand/               logo ukuran tampilan 1×–4× (dibuat dari assets/images)
  images/              logo asli VISWA dan UNESA (sumber, tidak diubah)
  fonts/               Plus Jakarta Sans (OFL)
  materials/ppt|lkpd/  manifest + gambar halaman hasil konversi
  questions/           manifest + bank soal JSON
materials_src/ppt|lkpd/  tempat berkas PPTX/PDF/DOCX sumber
tool/                  prepare_materials.py, make_brand_assets.py, make_app_icons.py, validate_assets.dart
test/                  unit, rendering, widget
integration_test/      alur lengkap di perangkat
```

Penjelasan lebih lanjut:

- [docs/arsitektur.md](docs/arsitektur.md) — lapisan, state, navigasi, siklus hidup simulasi, suara
- [docs/model-fisika.md](docs/model-fisika.md) — persamaan, asumsi, dan batasan tiap mode
- [docs/alur-aset.md](docs/alur-aset.md) — konversi PPT/LKPD, logo, ikon aplikasi, validasi aset
- [docs/skema-soal.md](docs/skema-soal.md) — format JSON bank soal

## Lisensi pihak ketiga

- Plus Jakarta Sans — SIL Open Font License 1.1 (`assets/fonts/OFL.txt`).
- `flutter_soloud` — sintesis nada sinus untuk fitur suara.
