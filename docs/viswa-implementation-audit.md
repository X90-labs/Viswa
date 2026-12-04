# Audit implementasi VISWA

Audit ini ditulis sebelum perubahan kode (commit dasar `b858d5b`, pohon kerja bersih) dan
dilengkapi di akhir pekerjaan. Semua klaim di bagian "Kondisi awal" diperiksa langsung pada kode
dan hasil perintah, bukan disalin dari dokumentasi lama.

## 1. Baseline terukur

| Item | Hasil |
|---|---|
| Flutter / Dart | 3.44.4 stable / 3.12.2 |
| `flutter analyze lib test tool integration_test test_driver` | 0 masalah |
| `flutter test` | 456 uji lulus, 0 gagal |
| `dart run tool/validate_assets.dart` | valid (PPT 0, LKPD 0, 4 bank soal = 34 soal) |
| `flutter doctor` | Android toolchain: `cmdline-tools` tidak ada, lisensi belum diterima (peringatan, tidak menghalangi build) |
| Perangkat | tidak ada perangkat fisik; AVD `Pixel_4` (Android 37.1, x86_64, KVM tersedia) |
| Log mentah | `artifacts/viswa-e2e/logs/baseline-*.log`, `flutter-doctor.log`, `versions.log` |

## 2. Arsitektur yang ada

- **Aplikasi**: `ViswaApp` membuat `AppServices` (bundle, `AssetCatalog`, repositori materi dan
  soal, `QuestionSessions`, pabrik `AudioEngine`) dan membagikannya lewat `AppScope`
  (`InheritedWidget`). `SplashGate` menjalankan `AppInitializer` lalu langsung menampilkan
  `AppShell`.
- **Navigasi nyata**: `SplashGate → AppShell` (empat tab, masing-masing `Navigator` sendiri di
  `IndexedStack`; `NavigationBar` < 600 dp, `NavigationRail` ≥ 600 dp). Tidak ada layar sambutan,
  pemilihan peran, maupun pembeda konten per pengguna.
- **Inventaris layar**: Splash, Beranda, Virtual Lab (5 mode), daftar Materi (PPT/LKPD),
  detail PPT, pembaca halaman, daftar Bank Soal, layar soal.
- **State**: `ChangeNotifier` + `ListenableBuilder` + `InheritedWidget`. Tanpa kerangka lain.
- **Model data**: `Question`/`QuestionBank` (skema 1, parser mengumpulkan `DataIssue`),
  `MaterialItem`/`MaterialManifest` (skema 1, `MaterialKind.ppt|lkpd`).
- **Aset**: `assets/brand/` (turunan logo 1×–4×), `assets/questions/` (manifest + 4 bank, 34 soal
  draf), `assets/materials/{ppt,lkpd}/manifest.json` (kosong). Tidak ada berkas sumber materi.
- **Audio**: `AudioEngine` (antarmuka) + `SoLoudAudioEngine` (nada sinus kontinu untuk Lab).
  Tidak ada efek suara antarmuka.
- **Pengaman arsitektur**: `test/unit/architecture_guard_test.dart` melarang komentar, warna mentah
  di luar `core/design`, WebView, `dart:io`/jaringan, dependensi runtime selain tiga paket, impor
  Flutter di domain/fisika, `print`, dan paket penyimpanan (`shared_preferences`, `hive`, dll).

## 3. Temuan

Klasifikasi: **P0** kebutuhan fungsional kritis, **P1** perbaikan UX/arsitektur penting,
**P2** perawatan dan kesiapan rilis.

### P0

| # | Temuan | Bukti |
|---|---|---|
| P0-1 | Tidak ada model peran, layar sambutan, maupun gerbang kode guru. Aplikasi langsung membuka `AppShell`. | `splash_screen.dart` (`destination = const AppShell()`); tidak ada `UserRole` di `lib/` |
| P0-2 | Bank soal memberi umpan balik benar/salah dan penjelasan seketika lewat "Periksa Jawaban", tanpa timer dan tanpa skor. Bertentangan dengan alur kuis berwaktu dengan kunci tertunda. | `question_session.dart` (`check`, `retry`, `isCorrect`); `question_screen.dart` (`_Feedback`) |
| P0-3 | Satu tampilan soal untuk semua orang, kunci jawaban selalu ikut terpasang di model yang dipakai widget. | `Question.correctOptionId` dipakai langsung di `question_screen.dart` |
| P0-4 | Terminologi LKPD tertanam di tipe data, manifest, dan teks UI; tidak ada varian murid/guru. | `MaterialKind.lkpd`, `AppAssets.lkpdManifest`, `home_screen.dart`, `materials_screen.dart` |
| P0-5 | Nama fitur masih "Bank Soal". | `AppStrings.navQuestions` |
| P0-6 | Tidak ada efek suara antarmuka. | `lib/` hanya berisi `AudioEngine` untuk nada Lab |
| P0-7 | Mesin suara Lab memanggil `SoLoud.instance.deinit()` pada `dispose()`. `SoLoud` adalah singleton, jadi bila efek suara memakai instance yang sama, membuang `AppShell` (misalnya saat ganti peran) mematikan efek suara. | `soloud_audio_engine.dart` `dispose()` |

### P1

| # | Temuan | Bukti |
|---|---|---|
| P1-1 | Splash hanya `LinearProgressIndicator` dengan jeda minimum 600 ms; tidak ada pengungkapan logo, gerak gelombang, atau suara. Inisialisasi teknis dan jeda merek tercampur dalam satu `Future.wait`. | `splash_screen.dart` |
| P1-2 | Tidak ada pengenal semantik stabil (`Semantics.identifier`) untuk otomasi. | `grep identifier: lib` kosong |
| P1-3 | Navigasi tab dan state sesi tidak dibersihkan saat konteks pengguna berubah (belum ada konteks pengguna). | `AppShell` hidup selama proses |
| P1-4 | Pengujian integrasi hanya mencakup splash, Lab, materi, satu soal; tidak ada kuis, peran, atau varian materi. | `integration_test/` |

### P2

| # | Temuan | Bukti |
|---|---|---|
| P2-1 | `applicationId = com.example.app` dan rilis ditandatangani kunci debug. Tidak diubah tanpa konfirmasi kepemilikan identitas dan kunci. | `android/app/build.gradle.kts` |
| P2-2 | Berkas yang tidak berkaitan dengan aplikasi terlacak git: `.env` (sisa backend Node/Nginx), `.playwright-mcp/*`, `docs/repomix-output.xml`. | `git ls-files` |
| P2-3 | Materi PPT/LKPD belum ada; 34 soal masih draf pengembang. Tidak boleh diisi dengan konten karangan. | manifest kosong, `docs/skema-soal.md` |
| P2-4 | Android Doctor: `cmdline-tools` hilang, lisensi belum diterima. | `flutter-doctor.log` |

Ikon peluncur Android sudah memakai logo VISWA asli (`mipmap-*/ic_launcher*.png`, diperiksa
visual), jadi bukan temuan.

## 4. Keputusan desain

1. **Peran di memori saja** (`RoleSession`, `ChangeNotifier`). `RoleGate` memilih antara
   `WelcomeScreen` dan `AppShell`; berganti peran membuang `AppShell` sehingga tidak ada shell
   ganda dan state Lab/kuis ikut dibuang.
2. **Kode guru**: `TeacherAccessCodeVerifier` dapat disuntikkan; implementasi produksi
   membaca `--dart-define=VISWA_TEACHER_ACCESS_CODE`. Tanpa nilai itu akses guru gagal aman.
   Pembatas percobaan (5 salah → kunci 30 dtk, berlipat) memakai jam monoton yang dapat
   disuntikkan. Ini gerbang kelas, bukan autentikasi.
3. **Kuis**: `QuizSession` (mesin status) memisahkan konten, pilihan, pengiriman, timer, skor,
   hasil, dan tinjauan. Widget murid hanya menerima `QuizQuestionView` yang tidak membawa
   kunci jawaban; kunci baru tersedia lewat `QuizResult` setelah sesi selesai.
4. **Timer**: berbasis selisih jam monoton (`QuizClock`), bukan hitungan tick. Dijeda saat
   aplikasi ke latar belakang, sisa waktu dipertahankan, dibatalkan saat sesi berakhir.
5. **Suara antarmuka** disintesis di Dart (WAV PCM dalam memori) dan dimainkan lewat
   `flutter_soloud` yang sama, tanpa aset audio dan tanpa dependensi baru. `SoLoudHost`
   menghitung referensi agar `deinit` hanya terjadi saat tidak ada pemakai.
   Bunyi benar/salah tidak dimainkan selama kuis (itu membocorkan jawaban); hanya di tinjauan.
6. **LKM**: kanonik `MaterialKind.lkm`, manifest skema 2 dengan `variants.student|teacher`.
   Manifest `lkpd` skema 1 tetap terbaca dan dianggap varian murid saja; tidak pernah
   ditampilkan sebagai varian guru.
7. **Tidak ada dependensi baru.** Daftar dependensi runtime tetap `flutter`,
   `flutter_localizations`, `flutter_soloud`.

## 5. Risiko regresi dan mitigasi

| Risiko | Mitigasi |
|---|---|
| Fisika/Lab berubah | Direktori `virtual_lab/physics`, `SimulationClock`, painter tidak disentuh; 456 uji dasar tetap dijalankan |
| Suara Lab dan efek berbagi `SoLoud` | `SoLoudHost` berhitung referensi; uji unit |
| Kunci jawaban bocor ke widget murid | Uji arsitektur: berkas presentasi murid dilarang menyebut `correctOptionId`, `correctOption`, `explanation` sebelum layar tinjauan |
| Aturan "tanpa skor/akun/persistensi" | Uji pengaman dipertahankan; hanya skor sesi dalam memori yang diizinkan, paket penyimpanan tetap dilarang |
| Manifest lama (`lkpd`) | Parser kompatibel + uji |

## 6. Strategi pengujian

Unit (peran, verifier, pembatas, kuis, timer palsu, skor, tinjauan, varian LKM, sintesis suara),
widget (sambutan, akses guru, kuis, hasil, tinjauan, penampil guru, LKM), integrasi Flutter
(alur utama), lalu Appium MCP di emulator (skenario A–I pada `artifacts/viswa-e2e/reports/e2e-report.md`).
Audio hanya dapat dibuktikan lewat tiruan dan log; kelayakan bunyi memerlukan uji dengar manual.

## 7. Hasil implementasi

| Temuan | Status | Di mana |
|---|---|---|
| P0-1 peran, sambutan, kode guru | selesai | `features/role`, `features/onboarding`, `app/role_gate.dart` |
| P0-2 kuis berwaktu, kunci tertunda, skor, tinjauan | selesai | `features/question_bank/{domain,state,presentation/student}` |
| P0-3 kunci tidak terjangkau widget murid | selesai | `QuizQuestionView`, uji arsitektur |
| P0-4 LKM kanonik dengan varian, kompatibel `lkpd` | selesai | `features/materials`, `tool/prepare_materials.py`, `tool/validate_assets.dart` |
| P0-5 nama fitur Bank Soal (menggantikan "MARI BERLATIH!" atas permintaan pemilik) | selesai | `AppStrings.navQuestions`, seluruh teks dan dokumen |
| P0-6 efek suara antarmuka | selesai | `core/audio` |
| P0-7 `deinit` singleton | selesai | `SoLoudHost` |
| P1-1 perkenalan merek | selesai | `splash_screen.dart`, `wave_motion.dart` |
| P1-2 pengenal semantik stabil | selesai | `SemanticId`, `Sid` |
| P1-3 pembersihan state saat ganti peran | selesai | `RoleSession.onRoleCleared` |
| P1-4 integrasi dan E2E | selesai | `integration_test`, `artifacts/viswa-e2e` |
| P2-1 `applicationId` dan tanda tangan rilis | **belum, perlu keputusan pemilik** | lihat §9 |
| P2-2 berkas tak terkait yang terlacak git | **belum, tidak diubah** | `.env`, `.playwright-mcp/`, `docs/repomix-output.xml` |
| P2-3 konten materi dan soal | **belum**, menunggu berkas dari pengampu | `docs/alur-aset.md` |

Tidak ada dependensi baru. Fisika, `SimulationClock`, `ExperimentController`, dan painter Lab tidak
berubah; satu-satunya berkas Lab yang disentuh adalah `soloud_audio_engine.dart` (memakai `SoLoudHost`).

### Berkas penting

Dibuat: `app/role_gate.dart`; `core/time/app_clock.dart`; `core/audio/{sfx,sfx_synth,soloud_host,soloud_sfx_engine}.dart`;
`features/role/**`; `features/onboarding/{welcome_screen,role_illustration}.dart`;
`features/question_bank/domain/quiz_models.dart`, `state/{quiz_session,question_navigator}.dart`,
`presentation/{student/*,teacher/*,question_widgets}.dart`; `shared/widgets/{semantic_id,sound_toggle,wave_motion}.dart`;
`assets/materials/lkm/manifest.json`; `materials_src/lkm/`; `docs/{pengujian,viswa-implementation-audit}.md`;
uji baru `quiz_session_test`, `role_access_test`, `sfx_test`, `role_flow_test`, `teacher_flow_test` (integrasi).

Diubah: `app/{app,app_services,app_initializer}.dart`, `shell/app_shell.dart`, `core/{strings,assets}.dart`,
`features/home`, `features/materials/**`, `features/question_bank/**`, `features/onboarding/splash_screen.dart`,
`shared/widgets/app_card.dart`, `tool/{prepare_materials.py,validate_assets.dart}`, `pubspec.yaml` (satu entri aset),
dokumen dan uji yang terdampak.

Dihapus: `question_bank/presentation/question_screen.dart` dan `state/question_session.dart` (umpan balik
seketika dan sesi per bank), karena bertentangan dengan alur kuis yang baru.

## 8. Hasil pengujian akhir

| Pemeriksaan | Dasar (sebelum) | Akhir |
|---|---|---|
| `flutter analyze lib test tool integration_test test_driver` | 0 masalah | 0 masalah |
| `flutter test` | 456 lulus | **601 lulus, 0 gagal** |
| `dart run tool/validate_assets.dart` | valid | valid (PPT 0, LKM 0, LKPD lama 0, 4 bank = 34 soal) |
| Pipeline materi pada PDF sintetis dan PPTX/PDF nyata | — | benar dan idempoten (keluaran identik byte demi byte) |
| E2E Appium di emulator | — | lihat `artifacts/viswa-e2e/reports/e2e-report.md` |

Uji yang menangkap cacat nyata selama pengerjaan: tata letak ubin hasil (overflow pada teks besar), header
kuis dan footer pada layar sempit, serta lima cacat dari E2E (tabel di laporan E2E). Baseline 456 uji dipertahankan;
uji yang bergantung pada umpan balik seketika dan nama lama diubah sesuai persyaratan baru, bukan dilemahkan.

## 9. Keputusan terbuka dan kesiapan rilis

Hal berikut **perlu keputusan atau tindakan pemilik**; tidak diubah secara diam-diam:

1. **Identitas aplikasi dan penandatanganan.** `applicationId = com.example.app` bentrok dengan proyek
   lain di mesin yang sama (terbukti saat E2E) dan rilis masih memakai kunci debug. Tentukan
   `applicationId` produksi dan kunci rilis (di luar kontrol versi), lalu ganti `signingConfig`.
2. **Kode akses guru.** Tentukan kode kelas dan masukkan hanya lewat `--dart-define=VISWA_TEACHER_ACCESS_CODE`
   pada build rilis; jangan di-commit. Pahami bahwa ini gerbang kelas, bukan autentikasi, dan seluruh aset guru
   (kunci dan LKM guru) ikut ada di APK.
3. **Konten.** Unggah PPT/PDF dan LKM (versi murid dan guru) ke `materials_src/` lalu jalankan
   `python3 tool/prepare_materials.py`. 34 soal masih draf pengembang dan perlu ditinjau guru. Contoh
   TeachEngineering yang dipakai untuk demo **tidak** dimasukkan ke repositori.
4. **Uji dengar manual** pada perangkat nyata, sebelum rilis (`docs/pengujian.md`).
5. **Suara perkenalan** otomatis diputar sekali saat peluncuran (sesuai kebutuhan) dan mengikuti pengaturan
   suara, tetapi pengaturan hanya di memori sehingga selalu aktif pada peluncuran berikutnya. Bila tidak
   diinginkan di kelas, ubah bawaan `SfxController` atau tambahkan penyimpanan preferensi (butuh persetujuan
   karena aturan "tanpa penyimpanan").
6. **Berkas tak terkait di git:** `.env` (sisa backend), `.playwright-mcp/`, `docs/repomix-output.xml`.
7. **Belum di-commit.** Seluruh perubahan masih di pohon kerja; tidak ada commit atau push yang dilakukan.
8. Doctor Android: `cmdline-tools` hilang dan lisensi SDK belum diterima (tidak menghalangi build).
