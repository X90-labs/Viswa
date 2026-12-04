# Audit VISWA — Alur Aplikasi dan Kapabilitas UI

**Tanggal audit:** 18 November 2026
**Cakupan:** repositori VISWA (Flutter) pada direktori root — `lib/`, `test/`, `tool/`, `assets/`, `docs/`, `integration_test/`
**Metode:** pembacaan langsung seluruh `lib/` (118 berkas Dart, ±12.000 baris), berkas `docs/` yang ada, manifest aset, lalu verifikasi dengan menjalankan `flutter analyze`, `flutter test`, dan `dart run tool/validate_assets.dart`.
**Kode bukti:** klaim bertanda *(kode)* menunjuk berkas yang dibaca; klaim bertanda *(jalankan)* menunjuk perintah yang benar-benar dieksekusi pada audit ini.
**Catatan:** dokumen ini adalah *foto keadaan sebelum* fitur peran, Bank Soal, LKM, dan efek suara ditambahkan. Keadaan terkini ada di [arsitektur.md](arsitektur.md) dan [viswa-implementation-audit.md](viswa-implementation-audit.md).
**Status hasil audit:** COMPLETE_WITH_WARNINGS — audit selesai; temuan dan keterbatasan ada di §9–§11. Tidak ada perubahan kode yang dilakukan.

---

## Ringkasan eksekutif

VISWA adalah aplikasi Flutter native **luring sepenuhnya** (tanpa WebView, iframe, jaringan, akun, atau server) untuk belajar gelombang bunyi di lingkungan Universitas Negeri Surabaya. Aplikasi terdiri dari empat tujuan utama di dalam shell: **Beranda → Virtual Lab (5 mode) → Materi (PPT/LKPD) → Bank Soal**. Rendering simulasi memakai `CustomPainter`; teks Indonesia; format angka Indonesia (koma desimal, titik ribuan); state memakai `ChangeNotifier` + `InheritedWidget` bawaan Flutter tanpa kerangka state tambahan.

Kesehatan teknis saat audit *(jalankan)*:

| Pemeriksaan | Perintah | Hasil |
|---|---|---|
| Analisis statis | `flutter analyze lib test tool integration_test test_driver` | **No issues found!** |
| Uji unit/widget/rendering | `flutter test` | **456 test lulus** (`All tests passed!`) |
| Validasi aset & manifest (paket terpasang) | `dart run tool/validate_assets.dart` | **Semua aset valid.** (34 soal di 4 bank: 8+10+8+8) |

Peringatan utama: `applicationId` masih `com.example.app` dan APK rilis masih ditandatangani debug key (README); manifest PPT/LKPD **kosong** (`"items": []`); 34 soal adalah **draf pengembang** yang belum ditinjau guru; satu commit git dan mayoritas berkas belum ter-commit (§9.2).

---

## 1. Inventaris proyek

### 1.1 Teknologi dan dependensi

- Flutter (Material), `flutter_localizations`, `flutter_soloud` (sintesis nada sinus untuk suara).
  Tidak ada dependensi jaringan/HTTP di `pubspec.yaml` *(kode)*.
- SDK: `^3.12.2`; `version: 1.0.0+1`; `applicationId` `com.example.app` *(kode + README)*.
- Font: PlusJakartaSans (OFL), 5 bobot (400/500/600/700/800).
- Platform: Android, iOS, Linux, macOS, Windows, web (direktori runner bawaan Flutter).

### 1.2 Struktur dan ukuran

```
lib/app/                 ViswaApp, AppServices/AppScope, AppInitializer, shell 4 tujuan
lib/core/                token desain (warna/tipografi/spacing/radius/ukuran/bayangan/breakpoint/motion),
                         AppStrings, AppAssets, AssetCatalog, validasi data, WindowClass, format angka
lib/features/onboarding/ Splash
lib/features/home/       Beranda
lib/features/virtual_lab/ domain (model, parameter cloning, LabRanges) · physics (murni Dart) ·
                         engine (SimulationClock, ExperimentController, AudioEngine/SoLoudAudioEngine) ·
                         rendering (CustomPainter per mode) · widgets & views
lib/features/materials/  domain (manifest + parser + validasi) · data (repository cache) · presentation
lib/features/question_bank/ domain (parser + validasi) · data (repository cache) · state (QuestionSession) · presentation
lib/shared/widgets/      AppCard, AppBanner, AsyncContent, FocusRing, OrganicBackground, BrandLogos,
                         Skeleton, StateViews (Empty/Error), DeferredBuild, AppRoute
```

Lapisan domain dan fisika tidak mengimpor Flutter/*dart:ui* (dijaga oleh `test/unit/architecture_guard_test.dart`) *(kode docs + test)*.

### 1.3 Kode bukti kunci

| Berkas | Isi penting |
|---|---|
| `lib/main.dart` | `main()` → `ViswaApp` (material init) |
| `lib/app/app.dart` | `MaterialApp(locale: id, supportedLocales: [id, en])`, `ThemeMode.light`, home = `SplashGate` |
| `lib/app/shell/app_shell.dart` | 4 tab, `IndexedStack`, `Navigator` per tab, `ShellActions` (selectTab/openLab) |
| `lib/features/onboarding/splash_screen.dart` | `SplashGate`: timeout 8 dtk, min durasi 600 md, gagal → `ErrorState` + Coba Lagi |
| `lib/features/virtual_lab/engine/experiment_controller.dart` | Mode, parameter, clamp, jam, suara, siklus hidup |
| `lib/features/question_bank/state/question_session.dart` | Sesi jawaban per bank (memori kerja, tanpa persistensi) |
| `lib/core/strings.dart` | Semua teks UI Bahasa Indonesia |

---

## 2. Peta alur navigasi lengkap

### 2.1 Diagram alur utama

```
                         ┌─────────────────────────────┐
                         │ main() → ViswaApp            │
                         │  AppScope(AppServices)       │
                         │  DefaultAssetBundle(bundle)  │
                         │  MaterialApp (light, id)     │
                         └──────────────┬──────────────┘
                                        ▼
                         ┌─────────────────────────────┐
                         │ SplashGate                   │
                         │  pramuat logo (unawaited)    │
                         │  AppInitializer.run():       │
                         │   1. catalog.invalidate()    │
                         │   2. catalog.assets() → logo │
                         │      tersedia? (wajib,      │
                         │      jika gagal → fase       │
                         │      failed)                 │
                         │   3. warm() PPT/LKPD/soal    │
                         │      (gagal → warning saja)  │
                         │  min 600 md · timeout 8 dtk  │
                         └──────┬───────────┬───────────┘
                    ready        │           │  failed / timeout
                                 ▼           ▼
                      ┌───────────────┐  ┌──────────────────────────┐
                      │ AppShell      │  │ ErrorState "Aplikasi     │
                      │ (destinasi)   │  │ belum siap" + detail +   │
                      └───────────────┘  │ tombol Coba Lagi (_start)│
                                         └──────────────────────────┘
```

### 2.2 Shell — empat tujuan, per-tab navigator

`AppShell` memegang satu `ExperimentController` (jam + suara lab) untuk seluruh aplikasi dan satu `Navigator` per tab di dalam `IndexedStack` — posisi dan state tiap tab bertahan selama aplikasi hidup *(kode)*.

| # | Tujuan | Nama route | Ikon | Root tab |
|---|---|---|---|---|
| 0 | Beranda | `/beranda` | `home_outlined/rounded` | `HomeScreen` |
| 1 | Virtual Lab | `/lab` | `science_outlined/rounded` | `LabScreen(controller: _lab)` |
| 2 | Materi | `/materi` | `menu_book_outlined/rounded` | `MaterialsScreen` |
| 3 | Bank Soal | `/soal` | `quiz_outlined/rounded` | `QuestionBankScreen` |

Responsivitas navigasi:

- **&lt; 600 dp (compact):** `NavigationBar` di bawah (`NavigationDestination` ×4, border atas tipis).
- **≥ 600 dp (medium):** `NavigationRail` di kiri, label selalu tampil.
- **≥ 840 dp (expanded):** `NavigationRail` ter-extend (ikon saja; `NavigationRailLabelType.none`), `VerticalDivider` selebar 1, konten melebar.
- Inset `SafeArea(end: false)` agar rail tidak tertutup gesture inset; `PopScope(canPop: false)` menangani tombol back.

### 2.3 Perilaku tombol back / gesture (Android)

```
PopScope(canPop: false):
  didPop == false → _handleBack():
    1. Bila Navigator tab aktif bisa pop → pop satu route (halaman detail/reader/soal).
    2. Bila tab aktif bukan Beranda → pindah ke tab Beranda.
    3. Bila tab Beranda → SystemNavigator.pop() (tutup aplikasi).
```

Mengetuk tab yang sudah aktif → `Navigator` tab itu `popUntil(isFirst)` *(kode)*.

Pindah dari tab Lab ke tab lain → `_lab.suspendForTab()` (jam dijeda, suara dimatikan); kembali ke Lab → `resumeFromTab()` (jam **hanya** melanjutkan bila tadinya berjalan; suara tidak pernah menyala otomatis) *(kode)*. Aplikasi ke latar belakang (lifecycle non-resumed) → `onAppBackgrounded()` (jam dijeda + suara mati; flag `_resumeAfterTab` direset) *(kode)*.

### 2.4 Beranda → tujuan lain

`ShellActions` (InheritedWidget) mengekspos `selectTab(int)` dan `openLab({mode})`.

```
HomeScreen
 ├─ Kartu hero "Mulai Eksperimen" (FilledButton.icon "Buka Virtual Lab")
 │     └─ actions.openLab()  →  tab Lab (tanpa mengganti mode; mode bertahan dari kunjungan terakhir)
 ├─ Strip "Eksperimen": 5 ModeChip (Intro · Measure · Two Sources · Reflection · Air Pressure)
 │     └─ actions.openLab(mode: X)  →  _lab.selectMode(X) lalu pindah ke tab Lab
 ├─ Kartu "Materi"  → selectTab(kMaterialsTab)   (deskripsi: "{n} PPT · {m} LKPD" dari manifest)
 └─ Kartu "Bank Soal" → selectTab(kQuestionsTab)  (deskripsi: "{k} bank soal")
```

Beranda memuat ringkasan via `loadHomeSummary()` (AsyncContent, skeleton `HomeSkeleton`). Kegagalan pemuatan masing-masing repositori ditangkap diam-diam (`catch (_) {}`) → nilai `null` → teks cadangan (`'PPT & LKPD'` / `'Latihan soal'`) *(kode)*.

### 2.5 Virtual Lab — alur dalam satu tab

```
LabScreen
 ├─ AppBar: judul "Virtual Lab" + IconButton ⓘ (tooltip "Bantuan mode <label>")
 │     └─ showHelpPanel(...) → modal bottom sheet (isScrollControlled, dragHandle, maxWidth 640, Escape menutup)
 ├─ DeferredBuild (frame pertama: LabSkeleton; frame kedua: LabBody)
 └─ LabBody — CallbackShortcuts: [Spasi]=togglePlay · [R]=reset
      └─ LayoutBuilder → WindowClass.fromWidth
           ├─ compact (<600 dp):
           │    SelectorMode → Canvas(aspect per mode) → PlaybackBar → ListView [
           │      kontrol, 'Pembacaan' (ReadoutGroup 1 kolom) ]
           │    Tinggi kanvas = min(maks(lebar/aspect, 240), maks(42% tinggi, 240));
           │    Bila tinggi ≥ 620 dp & teks ≤ 1.3× → kanvas+playback di-pin, sisanya ListView
           └─ wide (≥600 dp):
                SelectorMode → Row:
                  kiri  (flex 60 / 65 mulai 840 dp): kanvas scroll + PlaybackBar (bila muat)
                  kanan (flex 40 / 35):            ListView [PlaybackBar* bila split, kontrol, pembacaan]
                Bila ruang sisa < 180 dp → playback pindah ke kolom kanan ("split") supaya kanvas & Mulai tetap terlihat
```

Di dalam Lab, pergantian mode (`ModeSelector` / chip di Beranda / `openLab(mode:)`):

```
selectMode(mode):
  stopAudio (unawaited) · clock.reset() · pulses=[] · resumeAfterTab=false · notice=null · _mode=mode
reset():  sama + kembalikan parameter mode aktif ke default
```

State jam (`SimulationClock`): waktu fisik = Δt dinding ÷ 1000 × pengali ÷ … — lihat `slowdownFactor = 1000 / multiplier`. Pilihan kecepatan: **0,25× (×4000) · 0,5× (×2000) · 1× (×1000)**. Δt per frame dibatasi 100 ms *(kode)*.

Pintasan keyboard: Spasi = Mulai/Jeda; R = Reset; Escape = tutup panel bantuan *(kode)*.

### 2.6 Alur per mode Lab

Semua mode berbagi: kanvas `CustomPainter` dibungkus `CanvasFrame` (strip status di atas: **Berjalan/Dijeda ×faktor-perlambatan**; area gambar di bawah) → `GuardedCanvas` menangkap galat painter (memulihkan save/restore stack) → bila error: `CanvasErrorPanel` ("Kanvas tidak dapat digambar" + "Muat ulang mode") *(kode)*. Setiap mode punya `CanvasFrame.summary` (kalimat deksriptif untuk pembaca layar) yang diperbarui setiap frame via `describeXxx()` di `lab_summaries.dart`.

| Mode | Kanvas (aspect) | Interaksi kanvas | Kontrol | Pembacaan |
|---|---|---|---|---|
| **Intro** | `IntroWavePainter` gelombang sinus berjalan (1.45) | — | Slider f (100–2000 Hz, step 10) · Amplitudo (0–100 %, step 1) | Diatur (f, A, v) · Dihitung: T, λ, ω, k (+rumus) |
| **Measure** | `MeasurePainter`: gelombang + grafik di x=1,0 m (1.3) | Seret/ketuk menempatkan dua penanda jarak (x₁,x₂) di kanvas atas dan dua penanda waktu (t₁,t₂) di grafik bawah; penanda terdekat yang digeser | Slider f · 4 slider penanda (x₁,x₂: 0–4 m; t₁,t₂: 0–T×3 dalam ms) · switch **Tempel ke puncak** · FilledButton **Tandai** (menyimpan, maks 8 rekam, terakhir dibuang bila penuh) · OutlinedButton **Hapus pengukuran** | Diatur (f, v) · Dihitung (T, λ, v) · **Teramati** (λ_obs, T_obs, f_obs, v_obs + ketidakpastian ±1 px kanvas & deviasi %; deviasi v, plus daftar "Pengukuran tercatat" bila ada) |
| **Two Sources** | `InterferencePainter` peta tekanan 2 sumber titik (1.15) | Seret pendengar (posisi world) | Slider **Jarak sumber d** (0,2–3,0 m) · switch **Samakan frekuensi** (f₂ mengikuti f₁; f₂ nonaktif bila tertaut) · Slider f₁, f₂ (100–2000 Hz) · A₁, A₂ (0–100 %) · **Fase relatif φ** (0–360°, step 5) · switch **Tampilkan garis simpul** (● konstruktif / ✕ destruktif, bila f₁=f₂) · switch **Peredaman jarak** (amplitudo 1/√(1+r), bawaan mati) · 2 Slider posisi pendengar (x −2,5…2,5; y −2…2 m) | Diatur (d, f₁, f₂, A₁, A₂, φ, v) · Dihitung (λ₁, λ₂; catatan pelayangan bila f₁≠f₂) · Teramati/pendengar: r₁, r₂, Δr, Δr/λ (hanya f₁=f₂), jenis interferensi (konstruktif/destruktif/sebagian + ikon), rasio amplitudo resultan (%) |
| **Reflection** | `ReflectionPainter` pantulan spekular dari dinding (1.1) | Seret penerima (otomatis di-*push* ke sisi sumber dinding; notice menjelaskan) | SegmentedButton **Kontinu/Pulsa** · FilledButton **Kirim Pulsa** (hanya mode Pulsa, maks 6 pulsa aktif) · Slider f · **Posisi dinding** (0,5–3,0 m) · **Orientasi dinding** (−45…45°) · **Koefisien pantul** (0–100 %) · 2 Slider posisi penerima (x −0,5…4; y −2…2) | Diatur (mode, f, dinding, orientasi, koef.) · Dihitung: θᵢ = θᵣ (terhadap normal), jarak tempuh |S′R|, waktu tiba pantulan, waktu tiba langsung; bila tidak ada pantulan spekular → catatan "titik pantul berada di luar ujung dinding" |
| **Air Pressure** | `PressurePainter` tabung longitudinal + pita kompresi (1.05) | Seret Probe (x dunia) | Slider f · Amplitudo · **Posisi probe** (0–4 m) · switch **Tampilkan lintasan partikel** | Diatur (f, A, v) · Dihitung (λ, T) · Teramati: tekanan relatif di probe (%, cos terhadap fase simpangan) dan posisi probe — kartu diperbarui tiap frame |

Semua slider = `ParameterSlider`: tombol −/+, Slider terdivisi (jumlah step), nilai format Indonesia, slider men-*snap* dan men-*clamp* ke `LabRanges` (di luar rentang → nilai dijepit + notice "Nilai disesuaikan ke rentang yang valid." yang bisa ditutup) *(kode)*.

Tata letak bacaan memakai `ReadoutGroup`: 1 kolom bila &lt;480 dp, 2 kolom 480–719 dp, 3 kolom ≥720 dp.

### 2.7 Materi — alur

```
MaterialsScreen (AppBar Transparan + TabBar: [ikon slideshow] PPT · [ikon assignment] LKPD)
  └─ DefaultTabController(length 2) · latar OrganicBackground(light)
       └─ per jenis: MaterialList  (AsyncContent refresh:true, skeleton CardListSkeleton, 5 dtk timeout)
            ├─ manifest.items kosong → EmptyState "Materi belum tersedia" (teks berbeda PPT vs LKPD)
            ├─ grid responsif: compact 1 kolom · medium 2 · expanded 3; tinggi kartu tetap (PPT 292 / LKPD 360)
            └─ MaterialCard (AppCard + thumbnail cacheWidth 600 + judul + "{n} slide|halaman")
                 │
                 ├─ PPT  → MaterialDetailScreen (route push, appRoute: fade+scale 280 md)
                 │         preview 16:9 (cacheWidth 900) + deskripsi + FilledButton "Buka"
                 │         └─ → PageReaderScreen(item, MaterialKind.ppt)
                 └─ LKPD → PageReaderScreen(item, MaterialKind.lkpd)   (tanpa layar detail)
                          ※ LKPD: ketuk kartu langsung membuka pembaca

PageReaderScreen (butuh item; aspect PPT 16:9, LKPD 3:4)
 ├─ AppBar: BackButton + judul + IconButton grid_view ("Ikhtisar slide" / "Lompat ke halaman")
 │     └─ showModalBottomSheet(_OverviewSheet): grid thumbnail 3/4/5 kolom (lebar ≥600/≥840),
 │        sel terpilih diberi border primary 2,5 + label "…sedang dibuka"; tap → pop(index) → lompat
 ├─ PageView.builder (PageScrollPhysics; NeverScrollable bila sedang zoom)
 │     └─ _ZoomablePage: InteractiveViewer min 1× maks 4× (pinch) · double-tap toggle 2,5× (matriks manual)
 │         onDoubleTapDown menyimpan titik → translate ke titik tap; ketuk ganda lagi → kembali 1×
 ├─ "Halaman X dari Y" / "Slide X dari Y" — Semantics liveRegion
 └─ _ReaderControls (sebelumnya ‹ › berikutnya, tombol zoom_out_map saat zoom, Semantics liveRegion)
      · potret:  controls statis di bawah (Material putih + SafeArea)
      · lanskap: overlay melayang di atas kanvas (putih 92%); ketuk layar men-toggle;
                 otomatis hilang setelah 3 detik tidak disentuh (Timer), muncul lagi saat ketuk
 └─ Galat gambar per halaman: SkeletonFrame → 5 dtk timeout → ErrorState ("…tidak dapat dimuat",
      detail jalur aset + tombol Coba Lagi yang `imageCache.evict(AssetImage(asset))` lalu ulang)
```

Manifest materi (`assets/materials/{ppt,lkpd}/manifest.json`) saat audit: **keduanya `{"schemaVersion": 1, "type": …, "items": []}`** — alur EmptyState aktif; lihat `docs/alur-aset.md` untuk cara menambah *(kode)*.

### 2.8 Bank Soal — alur

```
QuestionBankScreen (AppBar transparan "Bank Soal" + OrganicBackground(light))
  └─ AsyncContent refresh:true (skeleton CardListSkeleton 4×132)
       ├─ kosong   → EmptyState "Belum ada bank soal"
       ├─ grid: compact 1 · medium 2 · expanded 2 kolom; tinggi kartu 190 × clamp(textScale,1..2.4)
       └─ per entri manifest:
            ├─ valid          → _BankCard (ikon ice "quiz", judul, deskripsi 2 baris,
            │                      tag "{n} soal" + tag topik pertama + "+k topik", tap → QuestionScreen)
            └─ rusak/tidak    → _BrokenBankCard (merah errorTint, "Tidak dapat dibuka",
                                 "Tampilkan/Sembunyikan detail" → SelectableText daftar masalah)

QuestionScreen(bank)  — sesi = AppScope.sessions.of(bank) (in-memory, bertahan per bank selama app hidup)
 ├─ AppBar: BackButton + judul bank + "Soal i / n" (tabular, liveRegion)
 ├─ Body (maxWidth 720, ListView, PageStorageKey 'soal-<bank.id>')
 │     ├─ _Meta: chip kesulitan (Mudah/Sedang/Sulit) + "Topik: <topik>"
 │     ├─ Teks soal (Semantics container) + gambar opsional (gambar hilang → AppBanner warning, soal tetap bisa dijawab)
 │     ├─ OptionTile × n (Huruf A,B,C…):
 │     │     idle → selected → (periksa) → correct / wrong / answerKey
 │     │     tap saat sudah diperiksa → no-op; semantics: radio + label status
 │     ├─ Belum diperiksa → FilledButton.large "Periksa Jawaban" (aktif hanya bila ada pilihan)
 │     └─ Sudah diperiksa → _Feedback:
 │           · banner Benar (sukses/check_circle) / Kurang tepat (error/cancel + "Jawaban benar: …")
 │           · kotak ice "Penjelasan" (ikon info) — teks explanation dari data
 │           · OutlinedButton "Coba Lagi" (reset pilihan+periksa untuk soal ini)
 ├─ Navigasi soal: FilledButton.tonal "Sebelumnya" / "Berikutnya" (nonaktif di ujung)
 └─ QuestionGrid (Wrap sel 40×40, sentral deep saat aktif, titik biru=selected, centang=checked)
```

`QuestionSession`: `AnswerProgress` = unanswered → selected → checked; `isCorrect` hanya setelah checked; memilih opsi pasca-periksa diabaikan; `goTo(target)` dipakai grid; `retry()` menghapus pilihan+periksa soal kini; maks satu sesi per bank; `QuestionSessions.clear()` dipanggil saat aplikasi dibuang (tidak ada tulis disk) *(kode)*. Tidak ada skor/persistensi — sesuai penjagaan arsitektur (§8).

### 2.9 Alur lintas fitur — Ringkasan kontrak layar & rute

| Rute (nama) | Layar | Cara masuk | Kembali |
|---|---|---|---|
| `/beranda` | HomeScreen (tab) | tab / `selectTab(0)` / back dari tab lain | SystemNavigator.pop() |
| `/lab` | LabScreen (tab) | tab / `openLab([mode])` | popUntil(tab) |
| `/materi` | MaterialsScreen (tab) | tab / `selectTab(2)` | popUntil(tab) |
| `/soal` | QuestionBankScreen (tab) | tab / `selectTab(3)` | popUntil(tab) |
| — (push) | MaterialDetailScreen | tap kartu PPT | BackButton / back |
| — (push) | PageReaderScreen | tap kartu LKPD / "Buka" di detail PPT | BackButton / back |
| — (push) | QuestionScreen | tap kartu bank | BackButton / back |

`appRoute<T>()` = `PageRouteBuilder` fade + scale 0,98→1 (280 md, curve fastOutSlowIn); `reducedMotion` → tanpa transisi *(kode)*.

---

## 3. Mesin keadaan tingkat aplikasi

Empat mesin keadaan dominan *(kode)*:

1. **SplashGate** — `loading` → `ready | failed`; `failed` menyimpan objek error (TimeoutException → teks "Persiapan melebihi 8 detik.") dan Coba Lagi menaikkan `_generation` (hasil lama diabaikan). `didChangeDependencies` satu kali (`_started`).
2. **AsyncContent** — `loading → ready | failed` (timeout 5 dtk; `generation` mengabaikan hasil basi; tombol retry memanggil ulang `load`).
3. **QuestionSession** — per soal: `unanswered → selected → checked`; `canCheck` = ada pilihan & belum diperiksa.
4. **AudioStatus** — `off → preparing → on` (gagal/dihentikan → `off`; tidak didukung → `unsupported` + `AudioNotice`); transisi `preparing`/`on` → `off` selalu memakai `_audioGeneration`.

Siklus hidup Lab (terikat shell):

| Peristiwa | Efek |
|---|---|
| Tekan Mulai / Jeda / Spasi | `SimulationClock.start/pause`; `isRunning` memengaruhi lencana & deskripsi a11y |
| Tekan Reset / tombol R | jam 0, parameter default mode aktif, pulsa kosong, suara mati, notice hilang |
| Pindah tab (dari Lab) | `suspendForTab()`: jam dijeda, suara mati, `_resumeAfterTab` disimpan |
| Kembali ke Lab | `resumeFromTab()`: jam mulai lagi hanya jika tadinya berjalan; suara tetap mati |
| Aplikasi ke latar belakang | `onAppBackgrounded()`: jam dijeda + suara mati + `_resumeAfterTab = false` |
| Ganti mode | jam reset, pulsa dihapus, suara dimatikan |
| Keluar aplikasi (dispose) | `dispose()`: suara dispose, jam dispose |

---

## 4. Kapabilitas UI — inventaris lengkap

### 4.1 Permukaan visual bersama (shared/widgets)

| Komponen | Kapabilitas |
|---|---|
| `OrganicBackground` (+`OrganicScrollView`) | Blob organik via `CustomPaint` (intensitas full/medium/light), `RepaintBoundary`, `ExcludeSemantics`; latar Beranda ikut menggulir (ruang bawah dicadangkan: `OrganicPainter.lowerShapeHeight`) |
| `BrandLockup` (`ViswaLogo`, `UnesaLogo`) | Lockup UNESA │ VISWA, logo dari `assets/brand` (1×–4×), fallback teks bila aset hilang; `Semantics: "Logo Universitas Negeri Surabaya"` / "Logo VISWA"; tinggi 96 (splash) / 32 (header) |
| `AppCard` | Kartu putih/putih-gradien (hero), radius lg/xl, shadow level1/2, `FocusRing`, Semantics button bila tappable |
| `AppRoute` | Transisi fade+scale 280 md; menghormati `reducedMotion` |
| `AsyncContent` | Skeleton → konten/galat + retry + timeout 5 dtk |
| `EmptyState` / `ErrorState` | Ilustrasi ikon lingkaran es + judul + pesan + (opsional aksi); ErrorState: liveRegion, toggle "Lihat/Sembunyikan detail" (SelectableText monospace), tombol Coba Lagi |
| `AppBanner` | info/success/warning/error liveRegion + tombol tutup opsional |
| `FocusRing` | Ring tepi 2 dp saat fokus keyboard (`FocusHighlightMode.traditional`) |
| `DeferredBuild` | Skeleton satu frame, lalu bangun konten berat |
| `Skeleton*` | SkeletonBox, IntrinsicHeightPlaceholder, HomeSkeleton, CardListSkeleton, LabSkeleton (harga kontras diuji di `organic_contrast_test`) |

### 4.2 Sistem desain (core/design)

- **Warna:** ice `#E4F2FD`, primary `#2196F3`, deep `#0E47A1`, success `#218653`, warning `#B7791F`, error `#C62828` (+ teks primer/sekunder, disabled, tint…) — konstan; tidak ada warna mentah di luar `lib/core/design` (dijaga `architecture_guard_test`).
- **Tipografi:** PlusJakartaSans; `AppText.pageTitle/sectionTitle/cardTitle/bodyLarge/body/caption/measurementValue/measurementUnit/button/wordmark`; fitur `tabular` untuk angka.
- **Skala:** spasi 2/4/8/12/16/20/24/32/48/64; radius 6/10/14/20/28/pill; sentuh minimum **48**; tombol besar 56; chip 40; canvas min 240; grid soal 40; reader max 960.
- **Breakpoint:** `WindowClass` — compact <600, medium ≥600, expanded ≥840 (dipakai shell, grid materi/soal, tata letak kanvas, jumlah kolom pembacaan).
- **Motion:** `instant/fast/normal/slow/page` (0/120/200/320/280 md), `pageCurve=fastOutSlowIn`; `AppMotion.resolve(d, reducedMotion:)` → 0 dtk bila reduced motion.
- **Format angka Indonesia:** ribuan titik, desimal koma, tanda minus "−", significant figures 3, digit tak hingga → "—" (`formatSignificant/formatFixed/formatInteger/milliseconds`).
- **Kontras WCAG:** `design_system_test` menghitung rasio; `organic_contrast_test` memeriksa setiap teks di atas latar organik ≥4.5:1 (3:1 teks besar) pada 12 kombinasi ukuran layar × skala teks, semua posisi gulir, termasuk logo tidak di atas biru pekat.

### 4.3 Kapabilitas per layar (checklist)

**Splash** — logo pramuat (tidak memblokir), progress indicator 160 dp, label semantics "VISWA, tagline. Sedang menyiapkan aplikasi.", AnimatedSwitcher loading→ready/failed, Coba Lagi.

**Beranda** — ringkasan jumlah materi/bank (AsyncContent, silent-fail), hero CTA, 5 chip mode cepat, 2 kartu tujuan, adaptasi 2-kolom→tumpuk bila lebar <420 dp & teks >1.3×.

**Virtual Lab** — app bar + tombol bantuan (pertinent bottom sheet), keyboard shortcuts, layout pinned/split/wide, kontrol per mode (lihat §2.6), kanvas terisolasi galat, badge status, bacaan 3 kategori (Diatur putih / Dihitung biru es / Teramati border primary), banner clamp, `ReadoutGroup` responsif, suara (§4.4), bantuan (§4.5).

**Materi** — tab PPT/LKPD, grid responsif + skeleton + empty + retry, kartu dengan pratinjau, detail PPT, pembaca gambar penuh: PageZoom (pinch 1–4×, double-tap 2.5×), navigasi tombol/geser, ikhtisar halaman, indikator liveRegion, kontrol lanskap yang hilang otomatis, galat per halaman yang bisa diulang.

**Bank Soal** — daftar bank, kartu tag topik/jumlah, kartu bank rusak (detail masalah), layar soal interaktif (lihat §2.8), penilaian langsung tanpa skor persisten.

**Lintas layar** — setiap konten async punya skeleton+galat+retry; Empty/Error konsisten; MaterialApp light-only; orientasi mengikuti perangkat (lanskap dikenali khusus oleh pembaca materi); label semantik + liveRegion untuk perubahan dinamis (halaman, hasil, status); `Semantics(header: true)` untuk heading.

### 4.4 Suara (audio)

Antarmuka `AudioEngine` → implementasi `SoLoudAudioEngine` (`WaveForm.sin`). Master volume **0,35**; rentang frekuensi **100–2000 Hz**; fade **40 md**; gain = (amplitudo/100)/jumlah suara. Inisialisasi baru saat tombol pertama kali ditekan; gagal → tombol "Suara tidak tersedia" (disabled) + `AudioNotice` ("Simulasi visual tetap berjalan."). Nada: Intro/Air Pressure 1 nada mengikuti amplitudo, Measure 1 nada, **Two Sources 2 nada** (gain dibagi), **Reflection: tanpa suara** (tombol menjadi "Tanpa suara", disabled). Perubahan parameter saat suara aktif → `_audio.update` *(kode)*. Pengali ×4000/×2000/×1000 pada lencana = 1000/pengali kecepatan *(kode + arsitektur.md)*.

Batas verifikasi audio: integrasi hanya memastikan status "Suara aktif" tercapai; keluaran bunyi **tidak** dinilai dengan pendengaran (docs/arsitektur.md).

### 4.5 Panel bantuan (mode help)

Setiap mode punya `ModeHelp.<mode>` = { tujuan, langkah bernomor, persamaan (raster teks monospace-tabular), catatan, **Batasan model** }. Ditampilkan via `showHelpPanel`: bottom sheet `isScrollControlled`, `useSafeArea`, drag handle, `maxWidth 640`, Escape menutup, heading ber-Semantics(header). Isi ringkas:

| Mode | Batasan model (kutipan isi) |
|---|---|
| Intro | Kurva sinus adalah model; bunyi longitudinal; amplitudo = relatif |
| Measure | Pengukuran dari model ideal; laboratorium nyata punya gangguan/redaman |
| Two Sources | 2D sederhana, tanpa pantulan & serapan ruangan |
| Reflection | Pemantulan spekular ideal; tanpa difraksi/serapan frekuensi/permukaan kasar |
| Air Pressure | Model longitudinal sederhana; bukan termodinamika gas; tekanan relatif |

### 4.6 Kanvas & painter (rendering)

`CanvasFrame` memisahkan strip status dari gambar; painters memilih posisi label adaptif terhadap ukuran dunia (label dipindah ke margin bila lanskap sempit; legenda Wall di sudut bawah yang tidak dilalui dinding; tinggi minimum grafik Air Pressure) — detail perilaku painter adaptif tercatat di `docs/arsitektur.md` *(doc)*. Layout kanvas dilaporkan ke controller via `reportPlotWidth()` (tabrakan layout diabaikan bila <0,5 px atau nilai tak hingga). Ketidakpastian pengukuran = 1 px kanvas dikonversi ke meter/detik *(kode)*.

### 4.7 Format & validasi data konten

- **Bank soal/manifest** — parser mengumpulkan *semua* `DataIssue` lalu melempar `DataValidationException` tunggal; layar bank menampilkan daftar masalah (lihat `_BrokenBankCard`). Pemeriksaan: `schemaVersion == 1`, regex nama berkas `^[A-Za-z0-9._-]+\.json$`, id unik, `questionCount` cocok, `correctOptionId` harus merujuk opsi yang ada, ≥2 opsi, difficulty `easy|medium|hard`, tipe `single_choice`, referensi gambar harus ada di AssetManifest, `pageCount` konsisten.
- **Materi manifest** — `pages` minimal 1 dan semua harus ada di AssetManifest; `aspectRatio` positif; `thumbnail` opsional harus ada; thumbnail bawaan = halaman pertama.
- **Repositori** — `loadString(cache: false)`; cache per jenis/bank di memori; `clear()` saat inisialisasi ulang & dispose.
- **Format angka** — lihat §4.2.

### 4.8 Aksesibilitas & i18n

- Semantik luas: button/selected/label/value/liveRegion/header/image; `ExcludeSemantics` untuk dekorasi; tombol ikon selalu punya tooltip Bahasa Indonesia.
- `reducedMotion` mematikan animasi (Splash switcher, AppRoute, PageReader swipe animation, logos fade).
- Skala teks dihormati (`textScaler`): pinning kanvas nonaktif >1.3×, kolom pembacaan 1–3, tinggi kartu bank diskalakan, header util `statusStripHeight`.
- Satu bahasa aktif: `id` (teks UI = `AppStrings`, semua Indonesia). `supportedLocales` mendeklarasikan `[id, en]` tetapi **tidak ada string Inggris** di aplikasi — locale `en` hanya memengaruhi widget delegates Material, bukan teks aplikasi *(kode)*.
- Kontras diverifikasi lewat test (§4.2).

### 4.9 Yang sengaja tidak ada (by design)

WebView/iframe/PHPET daring, jaringan, akun/login, skor/sertifikat, persistensi jawaban (SesiSoal hilang saat app ditutup), unggah, umpan balik guru, papan peringkat, dukungan tipe soal selain `single_choice`. Sebagian dijamin oleh `test/unit/architecture_guard_test.dart` (pelarangan warna mentah di luar design, larangan jaringan, larangan penyimpanan jawaban/akun/skor, larangan komentar di kode).

---

## 5. Uji otomatis dan bukti verifikasi

Inventaris `test/` (±364 pemanggilan `test`/`testWidgets` *(jalankan grep)*):

| Suite | Cakupan |
|---|---|
| `test/unit/architecture_guard_test.dart` | Layering domain/fisika vs Flutter; warna mentah; jaringan; jawaban/skor/akun; komentar di kode |
| `test/unit/design_system_test.dart` | Nilai token = spesifikasi; kontras WCAG warna |
| `test/unit/simulation_clock_test.dart` | Δt dibatasi, kecepatan, reset, step T/4 |
| `test/unit/experiment_controller_test.dart` | clamp+notice, mode, suspend/resume, audio generation, rekam maks 8 |
| `test/unit/wave_*`, `interference_*`, `reflection_*`, `pressure_*`, `measurement_*`, `parameter_range_*` | Fisika & rentang |
| `test/unit/question_data_test.dart`, `material_data_test.dart`, `shipped_assets_test.dart` | Parser & validasi manifest/soal/materi terpasang |
| `test/rendering/*` | Painter: tata letak kanvas, wave valid |
| `test/widget/*` | Aplikasi inti (`app_flow_test` 29 skenario), lab per mode, alur materi & soal, kontras organik, shared widgets |
| `test/helpers/memory_asset_bundle.dart` | Bundle memori untuk uji tanpa disk |
| `integration_test/` | `app_flow_test.dart` (splash→home→lab→materi→soal) & `materials_flow_test.dart` — butuh emulator (**tidak dijalankan dalam audit ini**) |

Hasil audit ini *(jalankan)*: analyze bersih; **456 lulus**; `validate_assets` valid.

---

## 6. Matriks ringkas kapabilitas

| Kapabilitas | Status | Catatan |
|---|---|---|
| Simulasi gelombang bunyi 5 mode (CustomPainter, 60 fps) | ✅ | Dibatasi `Ticker`, Δt ≤100 ms |
| Kontrol fisika tervalidasi (slider + clamp + notice) | ✅ | `LabRanges` §lampiran A |
| Suara sinus opsional (Intro/Measure/Two Sources/Air Pressure) | ⚠️ | Reflection tanpa suara; tak diverifikasi dengan pendengaran |
| Pengukuran dengan ketidakpastian 1 px & deviasi | ✅ | Measure |
| Rekam pengukuran | ✅ sesi | maks 8, tidak persisten |
| Pembaca materi gambar (zoom/ikhtisar/lanskap-overlay) | ✅ | Konten kosong saat ini |
| Bank soal interaktif (validasi ketat) | ✅ | 34 soal draf; hanya `single_choice` |
| Bantuan per mode + "Batasan model" | ✅ | Bottom sheet |
| Aksesibilitas (semantik, kontras, reduced motion, keyboard) | ✅ | Diuji kontras; keyboard lab saja |
| Responsif (compact/medium/expanded, rail/bar, teks 1–2.4×) | ✅ | Diuji widget test |
| Luring 100%; tanpa akun/skor/jaringan | ✅ | Dijaga architecture guard |
| Lokal `id` + `en` | ⚠️ | `en` hanya delegates Material; teks app Indonesia saja |
| i18n menyeluruh | ❌ | — |

---

## 7. Risiko, keterbatasan, dan fakta konten

### 7.1 Konten

1. Manifest PPT & LKPD **kosong** → tab Materi menampilkan EmptyState; README menegaskan materi belum ada; cara menambah: `tool/prepare_materials.py` + `docs/alur-aset.md`.
2. **34 soal = draf pengembang**, belum ditinjau guru (README). Skema: `docs/skema-soal.md`.
3. Logo: README menyatakan `assets/images` adalah sumber asli UNESA/VISWA; tidak ada perubahan dilakukan.

### 7.2 Distribusi & identitas aplikasi

4. `applicationId` = `com.example.app`; APK rilis ditandatangani **kunci debug** bawaan template; keduanya wajib diganti sebelum distribusi (README).
5. `version: 1.0.0+1`.

### 7.3 Repo hygiene (pada saat audit)

6. `git log` = **1 commit** ("first commit"); `git status` menunjukkan `README.md` termodifikasi (+104 baris) dan ~22 entri **untracked** termasuk `.gitignore`, `.metadata`, `docs/`, `android/`, `assets/`, `.env`, `.env.example`, `.playwright-mcp/`. `.env` tidak ter-track (baik) — isi tidak dibaca; pastikan tetap ter-ignore. Disarankan: *commit* pohon proyek dengan rapi sebelum rilis.

### 7.4 Teknis

7. Suara tidak dapat dinilai oleh mesin; verifikasi hanya status UI "Suara aktif" *(docs)*.
8. Ringkasan Beranda menelan semua galat pemuatan diam-diam → pengguna tidak diberi tahu bila manifest rusak (penampung kesalahan hanya di daftar tab terkait).
9. Timeout: AsyncContent 5 dtk; SplashGate 8 dtk; PageImage 5 dtk. Perangkat sangat lambat berpotensi sering gagal — masih ada jalan retry.
10. `supportedLocales: [id, en]` tidak sepenuhnya efektif karena teks aplikasi tidak terinternasionalisasi.
11. UI lanskap khusus dibedakan hanya di pembaca materi (overlay + auto-hide 3 dtk); layar lain mengikuti scroll biasa.
12. Animasi kanvas berat: RepaintBoundary + GuardedCanvas; perangkat rendah berpotensi frame drop (tidak ada pengukuran FPS dalam audit ini — UNKNOWN).

---

## 8. Kepatuhan terhadap batasan yang dijaga

`test/unit/architecture_guard_test.dart` + dependensi minimal memastikan: tanpa jaringan, tanpa akun/skor, tanpa penyimpanan jawaban, tanpa WebView, tanpa warna mentah di luar `lib/core/design`, tanpa komentar kode. Ini **keputusan produk yang disengaja** (privasi & kesederhanaan kelas) — mengubahnya adalah keputusan kurikulum, bukan sekadar perubahan teknis.

---

## 9. Temuan audit

### 9.1 Kekuatan (evidence-based)

- **K1.** Pemisahan berlapis tegas: domain/fisika murni Dart; UI ↔ engine lewat controller; dikuatkan test penjaga arsitektur *(kode + test)*.
- **K2.** Ketahanan terhadap data buruk di setiap titik: parser agregasi isu, bank rusak terisolasi, thumbnail fallback, galat painter dipulihkan, retry ada di semua async view *(kode)*.
- **K3.** Aksesibilitas diperlakukan sebagai sifat terukur: uji kontras multi-layar/multi-skala, liveRegion, reducedMotion, keyboard (Space/R/Escape), semantik tombol *(kode + test)*.
- **K4.** Responsif dirancang, bukan dijahit setelah jadi: `WindowClass` 3 tingkat memengaruhi shell, grid, kanvas, dan kolom pembacaan *(kode)*.
- **K5.** 456 test lulus; analyze bersih; guard konten aset valid *(jalankan)*.
- **K6.** Konsistensi bahasa & format angka Indonesia; dokumentasi `docs/` (arsitektur, model fisika, alur aset, skema soal) setara kode.

### 9.2 Peringatan (warnings)

- **W1.** Materi kosong (EmptyState aktif di produksi) — sengaja sampai aset disiapkan.
- **W2.** Soal 34 butir draf; butuh tinjauan guru sebelum dipakai di kelas.
- **W3.** Identitas/signing rilis belum siap (`com.example.app`, debug key).
- **W4.** Git: mayoritas proyek belum ter-commit; README dimodifikasi; perlu rapi sebelum rilis.
- **W5.** `en` locale dekoratif; tidak ada bundle string Inggris.
- **W6.** Ringkasan Beranda gagal diam-diam (lihat §7.4.8).
- **W7.** Uji integrasi emulator tidak dijalankan dalam audit ini — klaim "berjalan di perangkat" bergantung pada CI/emulator pengguna.

### 9.3 Keputusan desain yang perlu diketahui (bukan bug)

- **D1.** Tidak ada skor/persistensi jawaban — sesuai batasan kurikulum; bukan kekurangan.
- **D2.** Reflection = tanpa suara (sengaja: tidak ada nada referensi yang bermakna untuk pulsa pantul).
- **D3.** `Measure` merekam maks 8 pengukuran (memori sesi).
- **D4.** LKPD membuka pembaca langsung (tanpa layar detail) — inkonsisten ringan vs PPT; kemungkinan disengaja untuk alur tugas.
- **D5.** `_select`/`resumeFromTab` tidak pernah memulihkan suara — keamanan kelas (tidak ada bunyi mendadak).

---

## 10. Rekomendasi (tidak dieksekusi dalam audit ini)

Prioritas P0 (sebelum rilis):
1. Ganti `applicationId` → mis. `id.ac.unesa.viswa`; buat keystore rilis; `flutter build apk --release`; dokumentasikan.
2. Tinjau & setujui 34 soal oleh guru mapel; tambah bank via `docs/skema-soal.md` + `tool/validate_assets.dart`.
3. Isi manifest materi via `tool/prepare_materials.py`; tambah konten ke `assets/materials/**`; jalankan validator.
4. Rapikan git: satu pohon proyek ter-commit; pastikan `.env`/`build/`/`.playwright-mcp/` ter-ignore.

Prioritas P1:
5. Hilangkan atau implementasikan `en` (hapus `en` dari `supportedLocales` atau ekstrak `AppStrings` lewat arb file).
6. Tampilkan kesalahan ringkasan Beranda lewat `debugPrint`/banner saat manifest gagal (opsional, non-fatal).
7. Jalankan `flutter drive` integrasi di emulator; simpan screenshot ke artefak rilis.

Prioritas P2:
8. Profil `flutter run --profile` untuk frame kanvas di perangkat kelas rendah; pertimbangkan batasi FPS kanvas dua dimensi.
9. Sinkronkan `README.md` vs `docs/` (audit ini) — tautkan `docs/audit.md` di README.

---

## 11. Cakupan, keterbatasan audit, dan item UNKNOWN

- **Tidak dijalankan:** build APK, `flutter drive` di emulator/perangkat, uji pendengaran audio, pengukuran FPS, pengujian di perangkat fisik kelas, pemeriksaan visual screenshot.
- **Dibaca sebagian:** isi painter (rendering) diverifikasi lewat test + dokumentasi `docs/arsitektur.md`; fisika detail di `docs/model-fisika.md`; konversi/aset di `docs/alur-aset.md`; skema soal di `docs/skema-soal.md`.
- **UNKNOWN:** performa nyata di perangkat; angka kontras di luar 12 kombinasi yang diuji; isi `.env` (tidak dibaca); kondisi repo CI/remote.
- **Tidak ada perubahan kode/aset** oleh audit ini; hanya penambahan berkas `docs/audit.md` ini.

---

## Lampiran A — `LabRanges` (semua rentang kontrol Lab)

| Rentang | Min | Maks | Step | Default | Dipakai |
|---|---|---|---|---|---|
| `frequency` | 100 Hz | 2000 Hz | 10 | 440 | semua mode |
| `amplitude` | 0 % | 100 % | 1 | 50 | Intro/Measure/TwoSources/Pressure |
| `sourceDistance` | 0,2 m | 3,0 m | 0,05 | 1,0 | Two Sources (d) |
| `relativePhase` | 0° | 360° | 5 | 0 | Two Sources (φ) |
| `wallDistance` | 0,5 m | 3,0 m | 0,05 | 2,0 | Reflection |
| `wallAngle` | −45° | 45° | 1 | 0 | Reflection |
| `reflectionCoefficient` | 0 % | 100 % | 1 | 100 | Reflection |
| `rulerPosition` | 0 m | 4 m | 0,01 | 1 | Measure (x₁,x₂) |
| `timeMarker` | 0–1 | 0–1 (fraksi) | 0,005 | 0 | Measure (t₁,t₂) |
| `probePosition` | 0 m | 4 m | 0,01 | 2,0 | Air Pressure |
| `listenerX` / `listenerY` | −2,5/−2,0 | 2,5/2,0 | 0,05 | 0 / 1,6 | Two Sources |
| `receiverX` / `receiverY` | −0,5/−2,0 | 4,0/2,0 | 0,05 | 0 / 1,5 | Reflection |

Batas dunia: `axisLength 4 m · tubeLength 4 m · scopePeriods 3 · baseSlowdown 1000 · observationX 1,0 m · dinding half-length 1,8 m · margin penerima 0,1 m · bounds Two Sources (−2,5..2,5, −2..2) · bounds Reflection (−0,5..4, −2..2) · sumber Reflection di (0,0)` *(kode)*.

## Lampiran B — Peta berkas → tanggung jawab UI

| Berkas | Peran |
|---|---|
| `lib/app/app.dart` · `app_services.dart` · `app_initializer.dart` | Bootstrap, DI ringan (`AppScope`), inisialisasi toleran-gagal |
| `lib/app/shell/app_shell.dart` | Navigasi 4 tab, lifecycle Lab |
| `lib/features/onboarding/splash_screen.dart` | Splash & retry |
| `lib/features/home/home_screen.dart` | Ringkasan & entri |
| `lib/features/virtual_lab/widgets/lab_screen.dart` dkk. | Kerangka Lab, selector, playback, audio, bantuan, kanvas, bacaan |
| `lib/features/virtual_lab/widgets/views/*_view.dart` | Kontrol + bacaan per mode |
| `lib/features/virtual_lab/rendering/*.dart` | Painter per mode (`CustomPainter`) |
| `lib/features/materials/presentation/*.dart` | Daftar, detail, pembaca, ikhtisar |
| `lib/features/question_bank/**` | Daftar, layar soal, grid navigator, parser, sesi |
| `lib/shared/widgets/*.dart` | Komponen lintas layar (§4.1) |
| `lib/core/**` | Token desain, format angka, validasi data, WindowClass, string/aset |

## Lampiran C — Dokumen terkait

`docs/arsitektur.md` (lapisan & lifecycle) · `docs/model-fisika.md` (persamaan & batasan) · `docs/alur-aset.md` (materi & logo) · `docs/skema-soal.md` (format bank soal) · README.md (status konten & perintah).
