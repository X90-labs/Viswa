# Arsitektur VISWA

## Prinsip

- Satu aplikasi Flutter native. Simulasi digambar dengan `CustomPainter`; tidak ada WebView,
  iframe, atau simulasi daring. `test/unit/architecture_guard_test.dart` memeriksa hal ini
  secara otomatis, bersama larangan warna mentah di luar `lib/core/design`, larangan akses
  jaringan, larangan paket penyimpanan data, larangan komentar di kode, dan aturan khusus peran
  dan kuis (lihat "Batas data" di bawah).
- Tanpa kerangka state tambahan. State memakai `ChangeNotifier`, `ListenableBuilder`, dan
  `InheritedWidget` bawaan Flutter.
- Dependensi runtime hanya `flutter`, `flutter_localizations`, dan `flutter_soloud`. Efek suara
  antarmuka disintesis di Dart dan diputar lewat `flutter_soloud` yang sama.
- Semua teks dan penjelasan untuk pengguna berbahasa Indonesia. Kode ditulis tanpa komentar;
  penjelasan teknis ada di dokumen ini.

## Lapisan

| Lapisan | Lokasi | Isi | Boleh bergantung pada |
|---|---|---|---|
| Domain | `features/*/domain` | model data, peran, skor, parser JSON + validasi | Dart murni |
| Fisika | `virtual_lab/physics` | gelombang, interferensi, pemantulan, tekanan, pengukuran | Dart murni |
| State | `features/*/state` | `RoleSession`, `TeacherAccessController`, `QuizSession` | domain, Flutter (`ChangeNotifier`) |
| Engine | `virtual_lab/engine`, `core/audio` | `SimulationClock`, `ExperimentController`, mesin suara | domain, fisika, Flutter |
| Rendering | `virtual_lab/rendering` | painter per mode, `WorldView`, palet ilmiah | fisika, desain |
| Presentasi | `features/*/presentation`, `virtual_lab/widgets` | layar dan komponen | semua di atas |
| Data | `features/*/data` | repositori aset dengan cache | domain, `AssetBundle` |

Lapisan domain dan fisika tidak mengimpor Flutter maupun `dart:ui`; uji arsitektur menjaganya.
Fisika, domain, dan painter Lab juga tidak boleh mengimpor peran, kuis, atau efek suara.

## Alur aplikasi

```text
Peluncuran
  → SplashGate  (perkenalan merek ±2,2 dtk  ‖  AppInitializer, paralel)
  → RoleGate
        ├─ tanpa peran → WelcomeScreen
        │       ├─ Murid → RoleSession.enterStudent()
        │       └─ Guru  → TeacherAccessScreen → kode benar → RoleSession.enterTeacher()
        └─ ada peran  → AppShell (satu-satunya shell; Lab dan tab dibagi kedua peran)
```

- `ViswaApp` membuat `AppServices` (bundle aset, `AssetCatalog`, repositori materi dan soal,
  `RoleSession`, `TeacherAccessController`, `QuizSessions`, `SfxController`, `AppClock`, pabrik
  mesin suara Lab) lalu menyediakannya lewat `AppScope`. Saat dibuang, semua layanan ikut dibuang.
- `SplashGate` memisahkan inisialisasi teknis dari perkenalan merek. `AppInitializer` membaca
  daftar aset (wajib), lalu memuat awal manifest materi dan bank soal (kegagalan hanya menjadi
  peringatan). Perkenalan merek memakai `introDuration` (2200 ms); dengan "kurangi animasi" aktif
  menjadi 700 ms. Layar berpindah saat keduanya selesai, jadi inisialisasi yang cepat tidak
  menahan lebih lama dari durasi perkenalan. Kegagalan terkendali setelah 8 detik dengan tombol
  Coba Lagi dan detail galat. Logo dipramuat saat splash dimulai.
- `RoleGate` mendengarkan `RoleSession`. Tanpa peran ia menampilkan `WelcomeScreen`; dengan
  peran ia menampilkan satu `AppShell` (kunci `shell-<peran>`). Berganti peran membuang
  `AppShell` lama, sehingga tidak pernah ada dua shell, dan state Lab dan kuis ikut terbuang.
- `WelcomeScreen` tidak pernah berpindah otomatis. Dua kartu peran (Guru lebih dulu, lalu
  Murid) dengan ilustrasi `CustomPainter`, tombol aksi, umpan balik tekan, animasi masuk
  bertahap (nonaktif saat kurangi animasi), dan tombol suara.
- `AppShell` punya empat tujuan: Beranda, Virtual Lab, Materi, Bank Soal. Tiap tujuan
  memiliki `Navigator` sendiri di dalam `IndexedStack`. Lebar < 600 dp memakai `NavigationBar`;
  ≥ 600 dp memakai `NavigationRail` (diperluas mulai 840 dp). Tombol back Android menutup halaman
  di dalam tab dulu, lalu kembali ke Beranda; dari Beranda tombol back menutup aplikasi.
  Ganti peran tersedia di Beranda (ikon dengan dialog konfirmasi), bukan lewat tombol back.

## Peran

- `UserRole { student, teacher }` (domain murni). `RoleSession` menyimpan peran aktif hanya di
  memori dan menjalankan `onRoleCleared` saat peran dilepas atau berganti; `AppServices`
  memakainya untuk membuang sesi kuis aktif dan mengembalikan layar kode guru ke keadaan awal.
- Perbedaan murid dan guru ditentukan di tingkat presentasi dan data, bukan sekadar menyembunyikan
  label:

| Area | Murid | Guru |
|---|---|---|
| Bank Soal | pengantar → kuis berwaktu → hasil → tinjauan | penampil soal: kunci dan pembahasan langsung, tanpa timer, skor, atau sesi |
| LKM | hanya `variants.student` | hanya `variants.teacher` |
| Virtual Lab, PPT | sama | sama |
| Beranda | "Halo! Siap eksplorasi bunyi?" + lencana Mode Murid | "Halo, Guru! …" + lencana Mode Guru |

### Kode akses guru

- `TeacherAccessCodeVerifier` (domain) dapat disuntikkan. Implementasi produksi
  `ConfiguredCodeVerifier.fromEnvironment()` membaca `--dart-define=VISWA_TEACHER_ACCESS_CODE`
  dan membandingkan dalam waktu tetap terhadap panjang. Tidak ada nilai bawaan. Tanpa
  konfigurasi, layar kode menampilkan pesan konfigurasi dan akses selalu gagal aman.
- `TeacherAccessController` (hidup di `AppServices`, bukan di layar) memegang status
  (`idle/verifying/empty/denied/locked/notConfigured/granted`), jeda pemeriksaan minimum 350 ms,
  dan pembatas percobaan: 5 salah → kunci 30 detik, berlipat dua tiap putaran, maksimum 5 menit,
  memakai `AppClock` yang dapat disuntikkan. Kode kosong tidak mengurangi percobaan. Keluar dari
  peran guru mengembalikan status ke `idle` tetapi tidak menghapus kunci, sehingga memasuki guru
  selalu meminta kode lagi dan keluar-masuk tidak mereset hitungan.
- Kode tidak dicatat, tidak dicetak, tidak muncul di pesan galat, dan hanya dibaca di satu
  berkas (uji arsitektur menjaganya).
- **Keterbatasan:** kode yang tertanam pada biner luring adalah gerbang kelas, bukan autentikasi.
  Pihak yang menguasai berkas APK dapat mengekstraknya, dan semua aset (termasuk kunci jawaban dan
  halaman LKM guru) ada di bundel aplikasi tanpa enkripsi. Jangan menganggap konten guru
  terlindungi secara kriptografis. Pengamanan sesungguhnya memerlukan server dan akun, yang di luar
  lingkup aplikasi luring ini.

## Kuis Bank Soal (murid)

Fitur ini sebelumnya bernama "Bank Soal". Rute internal `/soal` tidak diubah.

### Mesin status `QuizSession`

```text
ready ──start()──▶ answering ──submit()──▶ submitted ──next()──▶ answering … ──▶ completed
                       │                                               ▲
                       └──waktu habis──▶ timedOut ──(jeda notifikasi)──┘
```

- `QuizSession` memisahkan konten (`QuizQuestionView`, tanpa kunci jawaban), pilihan
  (`select`), pengiriman (`submit`, mengunci jawaban dan menghentikan timer), timer, skor
  (`QuizScoring.evaluate`), hasil (`QuizResult`), dan tinjauan (`QuizReviewItem`).
- Selama `answering` dan `submitted`, widget murid hanya menerima `QuizQuestionView`. `result`
  bernilai `null` sampai fase `completed`; kunci dan pembahasan baru ada di `QuizResult.items`.
  Uji arsitektur melarang kode kuis murid (kecuali layar tinjauan) menyebut `correctOption`,
  `explanation`, atau `QuizReviewItem`.
- Tidak ada umpan balik benar/salah sebelum selesai. Setelah kirim hanya tampil konfirmasi netral
  yang mengunci jawaban. Pilihan yang belum dikirim saat waktu habis dihitung tidak dijawab.
- `QuizEvent` (`started/submitted/timedOut/advanced/completed`) disalurkan lewat `Stream`
  sinkron; layar memakainya untuk bunyi dan berpindah ke hasil.

### Timer

- Berbasis selisih jam monoton (`AppClock.now()`, `Stopwatch`), bukan jumlah tick:
  sisa = anggaran − (sekarang − waktuMulai). Pencacah `Timer.periodic` (200 ms) hanya memeriksa dan
  memperbarui `remainingSeconds` (`ValueListenable<int>`) bila detik tampil berubah.
- Hanya satu pegangan timer aktif pada satu waktu; kirim, selesai, `dispose`, dan `pause`
  membatalkannya. Callback susulan setelah `dispose` diabaikan.
- Siklus hidup: aplikasi ke latar belakang memanggil `pause()` (sisa waktu disimpan, tidak ada
  timer berjalan), kembali ke latar depan memanggil `resume()`. Tidak ada suara yang diputar ulang
  saat kembali.
- Durasi bawaan 20 detik (`QuizConfig.defaultSeconds`). Dapat diubah lewat
  `--dart-define=VISWA_QUIZ_SECONDS=<1..600>` (di luar rentang kembali ke 20); dipakai untuk uji
  otomatis, bukan produksi.
- Keluar saat kuis berjalan (tombol silang atau back) meminta konfirmasi; "Keluar" membuang sesi.

### Skor

`Nilai = jawaban benar ÷ jumlah soal × 100`; soal tidak dijawab dihitung salah. Tampilan
membulatkan ke bilangan bulat terdekat (`QuizResult.roundedScore`, mis. 7/9 → 78); nilai
sebenarnya ada di `QuizResult.score`. Hasil menampilkan benar, salah, tidak dijawab, total, dan
cincin nilai; tinjauan memakai stepper dengan grid nomor yang diberi tanda ✓ / ✗ / –.

### Batas data

Jawaban, hasil, peran, dan timer hanya hidup di memori selama sesi (`QuizSessions` menyimpan paling
banyak satu sesi aktif). Tidak ada penyimpanan, akun, jaringan, atau riwayat. Yang diizinkan:
peran, jawaban, dan hasil dalam memori serta status timer sementara. Yang tetap dilarang dan diuji:
paket penyimpanan, serialisasi hasil, jaringan, dan riwayat jawaban.

## Penampil guru

`QuestionNavigator` hanya menyimpan indeks soal. Layar guru menampilkan soal, opsi dengan kunci
ditandai, kartu jawaban benar, dan penjelasan sekaligus, dengan navigasi Sebelumnya/Berikutnya dan
grid nomor. Tidak membuat `QuizSession`, tidak menghitung skor, tidak ada timer.

## Materi dan LKM

- `MaterialKind` kini `ppt` dan `lkm`. `MaterialEntry` memetakan peran ke `MaterialItem`
  (halaman yang sudah terpilih). PPT sama untuk kedua peran; LKM memakai `variants.student` dan
  `variants.teacher`.
- Varian yang belum ada tidak pernah digantikan varian lain: kartu menampilkan "Versi guru belum
  tersedia." atau "Versi murid belum tersedia." dan tidak dapat dibuka. Uji widget memastikan
  bundel aset varian lain tidak pernah dibaca.
- Manifest `lkpd` skema 1 (lama) tetap terbaca dan dianggap varian murid saja. Repositori
  menggabungkan `assets/materials/lkm/manifest.json` (kanonik) dengan manifest `lkpd` lama bila ada;
  id yang sama dimenangkan manifest kanonik. Detail skema ada di [alur-aset.md](alur-aset.md).

## Virtual Lab

- `ExperimentController` menyimpan mode aktif dan parameter kelima mode, memvalidasi setiap
  nilai ke `LabRanges` (nilai di luar rentang dijepit dan pengguna diberi pemberitahuan), dan
  mengendalikan jam serta suara.
- `SimulationClock` memakai satu `Ticker`. Waktu fisik = waktu dinding / (1000 / pengali
  kecepatan); pengali 0,25×, 0,5×, 1× sehingga lencana menampilkan ×4000, ×2000, ×1000.
  Selisih per frame dibatasi 100 ms agar jeda frame panjang tidak melompatkan simulasi.
- Siklus hidup:
  - Simulasi tidak pernah berjalan otomatis; pengguna menekan Mulai.
  - Pindah tab: jam dijeda dan suara dimatikan; kembali ke Lab melanjutkan visual hanya bila
    sebelumnya berjalan. Suara tidak pernah menyala lagi otomatis.
  - Aplikasi ke latar belakang: jam dijeda dan suara dimatikan.
  - Ganti mode: jam di-reset, pulsa dihapus, suara dimatikan.
  - Ganti peran: `AppShell` dibuang bersama `ExperimentController`; Lab mulai dalam keadaan diam.
- Tata letak:
  - Kompak (< 600 dp): kanvas di atas, kontrol di bawah. Bila tinggi ≥ 620 dp dan skala teks
    ≤ 130%, kanvas dan tombol pemutaran disematkan; sisanya bergulir.
  - Lebar (≥ 600 dp): kanvas kiri 60% (65% mulai 840 dp), kontrol kanan. Tinggi kanvas
    mengikuti ruang nyata di bawah pemilih mode. Bila kanvas (minimal 180 dp) dan baris tombol
    tidak muat bersama, baris pemutaran pindah ke atas kolom kanan sehingga kanvas dan tombol
    Mulai tetap terlihat tanpa menggulir.
- Kanvas dibungkus `CanvasFrame`: strip status di atas (Berjalan/Dijeda + faktor perlambatan)
  dan area gambar di bawahnya, sehingga lencana tidak pernah menutupi isi kanvas.
  `GuardedCanvas` menangkap galat painter, memulihkan stack `save/restore` kanvas, lalu
  menampilkan panel galat dengan tombol muat ulang.
- Painter memilih penempatan label secara adaptif: label skala, sudut, legenda, dan skala
  warna dipindahkan ke margin samping bila area dunia kecil (lanskap), legenda Reflection
  memilih sudut bawah yang tidak dilalui dinding (dan bila perlu disusun menjadi dua baris),
  legenda Two Sources dan skala warna ditumpuk bila tidak muat berdampingan, dan grafik tekanan
  Air Pressure mempertahankan tinggi minimum (atau disembunyikan pada kanvas yang terlalu
  pendek).

## Suara

Dua jalur terpisah yang berbagi satu mesin `flutter_soloud`:

| Jalur | Kelas | Tujuan |
|---|---|---|
| Nada Lab | `AudioEngine` / `SoLoudAudioEngine` | nada sinus kontinu per mode, dikendalikan `ExperimentController` |
| Efek antarmuka | `SfxEngine` / `SoLoudSfxEngine`, `SfxController` | efek singkat sekali putar |

- `SoLoudHost` menghitung referensi ke singleton `SoLoud`: `init` sekali, `deinit` hanya saat
  pemakai terakhir melepas. Sebelumnya `SoLoudAudioEngine.dispose()` memanggil `deinit()` langsung,
  yang akan mematikan efek suara setiap kali `AppShell` dibuang (mis. saat ganti peran).
  Volume master 0,35 diatur host.
- Nada Lab tidak berubah: frekuensi 100–2000 Hz, fade 40 ms, satu nada (Intro, Measure, Air
  Pressure) atau dua nada (Two Sources), Reflection tanpa suara. Bila inisialisasi gagal, tombol
  menjadi "Suara tidak tersedia" dan visual tetap berjalan.
- Efek antarmuka (`SfxEvent`): `intro`, `transition`, `tap`, `roleSelect`, `correct`,
  `incorrect`, `timeout`, `complete`. `SfxSynth` merender WAV PCM16 mono 22,05 kHz di memori
  (nada sinus + harmonik kedua, envelope serangan/peluruhan, puncak dinormalisasi ke 0,8, semuanya
  < 1,5 detik, deterministik). Tidak ada berkas audio dan tidak ada dependensi baru. Nada benar
  naik, nada salah turun lembut, bukan buzzer.
- `SfxController`: aktif secara bawaan dengan volume 0,8; inisialisasi malas dan aman gagal
  (tanpa perangkat audio aplikasi tetap berjalan); hanya satu efek pada satu waktu (permintaan
  yang menunggu inisialisasi digantikan yang terbaru dan `SoLoudSfxEngine` menghentikan efek
  sebelumnya); mati → tidak ada suara; aplikasi ke latar belakang → `suspend()` menghentikan dan
  memblokir suara, kembali ke latar depan tidak memutar ulang apa pun.
- Tombol suara ada di sambutan, Beranda, Bank Soal, pengantar, dan kuis. Pengaturan hanya di
  memori.
- **Bunyi benar/salah tidak dimainkan selama kuis**, karena itu membocorkan jawaban. Selama kuis
  hanya `tap` (kirim, lanjut) dan `timeout`; bunyi `complete` saat hasil tampil; `correct`/`incorrect`
  hanya saat melihat tiap soal pada tinjauan. Bunyi perkenalan diputar sekali di splash dan itu
  satu-satunya suara otomatis; ia mengikuti pengaturan suara.
- Uji otomatis memakai `FakeAudioEngine` dan `FakeSfxEngine`. Uji integrasi dan Appium hanya dapat
  membuktikan bahwa efek dipicu; kelayakan dan keterdengaran bunyi memerlukan uji dengar manual
  (lihat [pengujian.md](pengujian.md)).

## Data dan galat

- Repositori membaca aset dengan `loadString(cache: false)` agar kegagalan tidak ikut tersimpan
  di cache bundle; hasil sukses disimpan di cache repositori.
- Parser mengumpulkan semua masalah (`DataIssue`) lalu melempar satu
  `DataValidationException`; layar menampilkan pesan yang bisa ditindaklanjuti dan detail
  teknis yang bisa dibuka.
- `AsyncContent` menampilkan skeleton, lalu konten atau galat. Batas waktu 5 detik berubah
  menjadi galat yang dapat dicoba lagi; hasil percobaan lama diabaikan.
- Bank soal yang rusak tidak menjatuhkan daftar: bank lain tetap bisa dibuka dan bank yang rusak
  menampilkan detail masalah. Manifest LKM yang rusak hanya menjatuhkan tab LKM; tab PPT tetap
  berfungsi.

## Desain dan aksesibilitas

Token warna, tipografi, spacing, radius, ukuran, bayangan, breakpoint, dan motion ada di
`lib/core/design`. `test/unit/design_system_test.dart` mencocokkan nilai token dengan
spesifikasi dan menghitung kontras WCAG. `test/widget/organic_contrast_test.dart` memeriksa
bahwa setiap teks yang tergambar di atas latar organik memenuhi 4,5:1 (3:1 untuk teks besar) dan
logo tidak berada di atas biru pekat, pada 12 kombinasi ukuran layar dan skala teks.

Di Beranda latar organik ikut bergulir bersama konten. Logo UNESA dan logo VISWA selalu tampil
berdampingan lewat `BrandLockup` (UNESA di kiri, dipisah garis tipis).

- **Semantik:** kontrol penting memakai `Semantics.identifier` stabil lewat `SemanticId` dan
  konstanta `Sid` (`lib/shared/widgets/semantic_id.dart`), mis. `welcome.student`,
  `welcome.teacher`, `teacher.access_code`, `teacher.submit_code`, `quiz.start`, `quiz.question`,
  `quiz.timer`, `quiz.answer.option_a`, `quiz.answer.submit`, `quiz.next`, `quiz.finish`,
  `quiz.result.score`, `quiz.review`, `materials.lkm.student`, `materials.lkm.teacher`,
  `navigation.virtual_lab`. Pengenal ini tampil sebagai `resource-id` Android untuk otomasi.
- **Pembaca layar:** progres soal dan konfirmasi jawaban memakai `liveRegion`. Hitung mundur tidak
  diumumkan tiap detik; hanya sisa 10 dan 5 detik serta waktu habis yang diumumkan. Label timer
  tetap dapat dibaca kapan saja.
- **Gerak:** `AppMotion.resolve` dan `MediaQuery.disableAnimations` meniadakan animasi masuk,
  pengungkapan logo, cincin nilai, dan transisi bila "kurangi animasi" aktif.
- **Tata letak sempit:** pada layar sempit atau teks sangat besar, tombol Kirim/Lanjut bergulir
  bersama konten sementara timer tetap tersemat; header membungkus, bukan meluap.

## Pengujian

Lihat [pengujian.md](pengujian.md) untuk perintah, lapisan uji, dan skenario E2E Appium.
