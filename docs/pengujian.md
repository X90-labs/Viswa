# Pengujian VISWA

## Lapisan uji

| Lapisan | Lokasi | Cakupan |
|---|---|---|
| Unit | `test/unit` | peran, verifier dan pembatas kode guru, skor kuis, `QuizSession` + timer palsu, parser materi (skema 1/2/lkpd), sintesis efek suara, `SoLoudHost`, pengaman arsitektur, fisika Lab |
| Rendering | `test/rendering` | painter Lab |
| Widget | `test/widget` | sambutan, akses guru, ganti peran, kuis murid, hasil, tinjauan, penampil guru, LKM murid/guru, kontras, responsif |
| Integrasi Flutter | `integration_test` | alur utama di perangkat (`app_flow_test`, `materials_flow_test`, `teacher_flow_test`) |
| E2E perangkat | Appium MCP | alur nyata di emulator; skenario di bawah |

Alat bantu uji: `FakeClock` (timer deterministik tanpa menunggu), `FakeSfxEngine`,
`FakeAudioEngine`, `MemoryAssetBundle`, dan `pumpApp(... role:, clock:, quizConfig:, teacherVerifier:)`.

## Perintah

```bash
flutter analyze lib test tool integration_test test_driver
flutter test
dart run tool/validate_assets.dart

flutter test test/unit/quiz_session_test.dart
flutter test test/widget/questions_flow_test.dart
```

### Uji integrasi di perangkat

```bash
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_flow_test.dart -d <id-perangkat> \
  --dart-define=VISWA_IT_SCREENSHOTS=true

flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/teacher_flow_test.dart -d <id-perangkat> \
  --dart-define=VISWA_TEACHER_ACCESS_CODE=<kode-uji> \
  --dart-define=VISWA_IT_TEACHER_CODE=<kode-uji>
```

`teacher_flow_test` dilewati bila `VISWA_IT_TEACHER_CODE` kosong. Tambahkan
`--dart-define=VISWA_IT_AUDIO=true` untuk ikut menguji tombol suara Lab (memutar nada sungguhan).

## E2E Appium MCP

Alat Appium tidak ditambahkan ke runtime aplikasi; ia mengendalikan APK dari luar lewat
UiAutomator2. Flutter menampilkan pohon semantiknya sebagai pohon aksesibilitas Android, sehingga
`Semantics.identifier` menjadi `resource-id` dan label menjadi `content-desc` (strategi
`accessibility id` dan `id`). Driver Flutter khusus tidak diperlukan.

Build APK uji dengan kode uji sekali pakai dan timer yang dikendalikan:

```bash
flutter build apk --debug \
  --dart-define=VISWA_TEACHER_ACCESS_CODE=<kode-uji-acak> \
  --dart-define=VISWA_QUIZ_SECONDS=20      # produksi: 20; uji cepat: 2
```

Build rilis dengan kode guru produksi. Berkas `dart_defines.local.json` diabaikan git dan berisi
`VISWA_TEACHER_ACCESS_CODE`; jangan di-commit.

```bash
flutter build apk --release --dart-define-from-file=dart_defines.local.json
```

Catatan penting dari pelaksanaan:

- `applicationId` template (`com.example.app`) dipakai banyak proyek lokal. Appium **melewati
  pemasangan** bila paket dengan versi yang sama sudah terpasang, sehingga yang diuji bisa aplikasi
  lain. Pakai AVD yang bersih dan `appium:enforceAppInstall: true`, dan periksa `lastUpdateTime`
  paket sebelum menguji.
- Emulator tanpa GPU (swiftshader) lambat saat start dingin: layar hitam beberapa detik, lalu
  splash sistem, lalu intro Flutter. Ini bukan galat aplikasi.
- Jangan mencetak kode uji ke log atau laporan.

### Skenario

| Kode | Skenario | Pengenal utama |
|---|---|---|
| A | Start: intro merek, logo UNESA dan VISWA, sambutan | `welcome.student`, `welcome.teacher` |
| B | Masuk murid, Lab, Materi, LKM, Bank Soal; fitur guru tidak terjangkau | `navigation.*`, `role.badge` |
| C | Akses guru: kosong, salah, berulang kali salah (kunci), kode benar, kembali | `teacher.access_code`, `teacher.submit_code`, `teacher.access_error` |
| D | Kuis murid lengkap: pengantar, soal, kirim, timeout, hasil, tinjauan | `quiz.*` |
| E | Penampil guru: kunci dan pembahasan langsung | `teacher.question`, `teacher.correct_answer`, `teacher.explanation` |
| F | LKM: pemisahan varian murid dan guru, varian hilang | `materials.lkm.student`, `materials.lkm.teacher` |
| G | Regresi Virtual Lab: lima mode, Mulai/Jeda/Reset, ganti tab, latar belakang | `navigation.virtual_lab` |
| H | Suara: tombol suara, mute, latar belakang | `sound.toggle` |
| I | Responsif dan siklus hidup: rotasi, teks besar, back, latar belakang, ganti peran | — |

Hasil dan bukti ada di `artifacts/viswa-e2e/` (`screenshots/`, `logs/`, `reports/e2e-report.md`).

## Yang tidak dapat dibuktikan otomatis

- **Kualitas dan keterdengaran bunyi.** Appium dan uji unit hanya membuktikan bahwa efek dipicu pada
  peristiwa yang benar, tidak terjadi saat mati atau di latar belakang, dan gagal dengan aman.
  Emulator headless dijalankan tanpa audio.
- **Uji dengar manual (wajib sebelum rilis)**, di perangkat nyata dengan volume media sedang:
  1. Buka aplikasi: bunyi perkenalan lembut, tidak mengagetkan, hanya sekali.
  2. Ketuk tombol dan pilih peran: klik pendek dan konfirmasi lembut.
  3. Selesaikan kuis: tidak ada bunyi benar/salah selama kuis; bunyi waktu habis lembut; bunyi
     selesai positif saat hasil tampil.
  4. Pada tinjauan: nada naik (benar) dan nada turun lembut (salah), bukan buzzer.
  5. Matikan suara: semua efek senyap. Pindahkan aplikasi ke latar belakang: tidak ada suara dan
     tidak ada bunyi susulan saat kembali.
  6. Pastikan nada Lab (Virtual Lab) tetap bekerja dan tidak terputus oleh efek.
