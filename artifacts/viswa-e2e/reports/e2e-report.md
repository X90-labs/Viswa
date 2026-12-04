# Laporan E2E VISWA (Appium MCP, Android)

Tanggal: 2026-11-18. Semua hasil di bawah berasal dari eksekusi nyata di emulator Android; setiap
tangkapan layar ada di `../screenshots/` dan log di `../logs/`. Tidak ada hasil yang dikarang.

## Lingkungan

| Item | Nilai |
|---|---|
| Perangkat | AVD `Viswa_E2E` (klon konfigurasi Pixel 4, Android 37.1 x86_64, 1080×2280, 440 dpi), headless, GPU perangkat lunak, tanpa audio |
| Otomasi | Appium MCP (UiAutomator2 tertanam), sesi dibuat dengan `appium:enforceAppInstall` |
| Build | APK debug dari kode saat ini; kode uji guru acak sekali pakai lewat `--dart-define` (tidak dicetak ke log atau laporan) |
| Timer | build 20 detik (bawaan produksi) dan build 2 detik (konfigurasi uji terkendali) |
| Materi | repositori kosong; build demo memakai contoh dari TeachEngineering (lihat catatan lisensi) |

Strategi lokator: UiAutomator2 mengekspos `Semantics.identifier` sebagai `resource-id` tanpa awalan paket,
sehingga dipakai `-android uiautomator` dengan `new UiSelector().resourceId("welcome.student")`
(strategi `id` menambahkan awalan paket dan tidak cocok). Koordinat hanya dipakai untuk tombol yang
posisinya sudah dibaca dari pohon aksesibilitas.

## Temuan lingkungan yang penting

1. **`com.example.app` bentrok dengan proyek lain.** AVD `Pixel_4` milik pengguna sudah memuat aplikasi
   lain ber-`applicationId` sama (terpasang 2026-11-10, logo hijau/kesehatan). Appium melewatkan
   pemasangan karena versi sama, sehingga uji pertama mengenai aplikasi yang salah. Terdeteksi dari
   `dumpsys package` (`lastUpdateTime`) dan tangkapan layar yang bukan logo VISWA. Perbaikan: AVD bersih
   `Viswa_E2E`, `enforceAppInstall`, dan verifikasi `lastUpdateTime`. Aplikasi pengguna di `Pixel_4`
   tidak dihapus. Catatan: sesi awal sempat memasang helper `io.appium.*` ke `Pixel_4`.
2. Start dingin di emulator perangkat lunak lambat (layar hitam, lalu splash sistem, lalu intro Flutter).
3. Latensi tiap panggilan alat Appium 1–4 detik; pada timer 20 detik beberapa soal habis waktu sebelum
   sempat dijawab. Skor diverifikasi dengan membandingkan layar tinjauan dengan tabel kunci dari berkas
   JSON, bukan dengan log tindakan saya.

## Hasil per skenario

| Skenario | Hasil | Bukti |
|---|---|---|
| A Start: intro merek, logo, sambutan | **Lulus** | `welcome.png`, `launcher-icon.png`, `intro/startup-contact-sheet.png`, `logs/startup-adb.mp4` |
| B Murid: Beranda, Lab, Materi, LKM, MARI BERLATIH!, fitur guru tidak terjangkau | **Lulus** | `student-home.png`, `student-lkm*.png`, `quiz-intro.png` |
| C Akses guru: kosong, salah, berulang (kunci), kembali, kode benar | **Lulus** (setelah perbaikan, lihat bawah) | `teacher-access*.png`, `teacher-home.png` |
| D Kuis murid lengkap, timeout 20 detik nyata, skor, tinjauan | **Lulus** | `quiz-*.png`, `answer-review*.png` |
| D' Kuis 2 detik: delapan soal habis waktu otomatis | **Lulus** | `quiz-result-all-timeout.png` |
| E Penampil guru | **Lulus** | `teacher-question.png` |
| F LKM: varian murid dan guru, varian hilang, konten nyata | **Lulus** | `student-lkm*.png`, `teacher-lkm*.png` |
| F' PPT nyata: daftar, detail, slide, zoom, ikhtisar, lompat | **Lulus** | `ppt-*.png` |
| G Regresi Virtual Lab | **Lulus** | `lab-*.png` |
| H Suara | **Sebagian** (status dan pemicu; bunyi tidak dapat didengar) | tombol suara, `logs/device-logcat.log` |
| I Responsif dan siklus hidup | **Sebagian** (lihat keterbatasan) | `landscape-result.png`, `large-text-result.png` |

### Rincian yang diverifikasi di perangkat

- **Identitas:** ikon peluncur menampilkan logo VisWa; splash sistem Android 12+ menampilkan logo VisWa;
  sambutan menampilkan logo UNESA dan VISWA dengan teks alt (`Logo Universitas Negeri Surabaya`,
  `Logo VISWA`). Tidak ada merek Flutter bawaan.
- **Sambutan:** judul "Selamat Datang di VisWa!", deskripsi, kartu Guru dan Murid, `welcome.teacher`
  dan `welcome.student` sebagai `resource-id`; kedua tombol peran terlihat tanpa menggulir; tetap di
  layar sampai peran dipilih.
- **Kuis (murid):** pengantar menampilkan 8 soal, 20 detik, rumus nilai, dan pemberitahuan bahwa
  benar/salah dibuka setelah selesai; tombol Mulai tersemat dan tidak tertutup navigasi. Kuis layar
  penuh tanpa bilah tab. `SOAL 01 / 08`, timer `Sisa waktu` menghitung mundur dan berubah merah di
  ≤5 detik. Kirim nonaktif sampai ada pilihan. Setelah kirim: semua opsi terkunci, hanya "Dipilih" dan
  konfirmasi netral; **pohon aksesibilitas tidak memuat satu pun kata benar/salah/penjelasan/kurang
  tepat**; timer berhenti. Soal 3 habis waktu 20 detik nyata dan otomatis berpindah ke soal berikutnya
  tanpa menampilkan kunci. Soal terakhir menampilkan tombol `quiz.finish`.
- **Skor:** hasil `Nilai: 25`, Benar 2, Salah 4, Tidak dijawab 2, Total 8 = 2 ÷ 8 × 100. Diverifikasi
  mandiri dengan tabel kunci `gelombang-bunyi.json` (jawaban A: soal 1 dan 5 benar; soal 2, 6, 7, 8
  salah; soal 3 dan 4 habis waktu).
- **Tinjauan:** grid 1 ✓, 2 ✗, 3 –, 4 –, 5 ✓, 6 ✗, 7 ✗, 8 ✗ sesuai; soal salah menampilkan jawaban murid
  ("Kurang tepat"), kunci (hijau), dan penjelasan; soal tidak dijawab menampilkan kunci dan penjelasan
  tanpa "Jawabanmu". Back: Tinjauan → Hasil → Pengantar, aplikasi tetap terbuka.
- **Timer 2 detik:** pengantar menampilkan "2 detik"; delapan soal habis waktu otomatis dalam ±27 detik
  (2 detik + jeda notifikasi 1,4 detik) → Nilai 0, Tidak dijawab 8.
- **Akses guru:** kolom tersamarkan (`••••`) secara visual dan di pohon aksesibilitas (teks asli tidak
  muncul), tombol tampil/sembunyikan, kode kosong → "Masukkan kode akses terlebih dahulu.", salah →
  "Kode akses salah. Sisa percobaan: 4." tanpa menggemakan kode, lima kali salah → "Terlalu banyak
  percobaan salah. Coba lagi dalam 29 detik." dan tombol nonaktif, keyboard tidak merusak tata letak,
  kunci tetap berlaku setelah keluar dan masuk lagi, kode benar → Beranda guru ("Mode Guru").
- **Ganti peran:** murid → sambutan → guru dan guru → sambutan → murid; kode diminta lagi untuk guru.
- **Penampil guru:** kunci (`teacher.correct_answer`) dan penjelasan (`teacher.explanation`) langsung
  tampil; pohon tidak memuat timer, "Mulai Latihan", "Kirim Jawaban", atau skor.
- **PPT (PPTX nyata, 21 slide):** daftar dengan thumbnail slide pertama, detail dengan keterangan, pembaca
  "Slide n dari 21", sebelumnya nonaktif pada slide 1, ketuk-ganda memperbesar 2,5× dengan tombol
  "Setel ulang zoom", ikhtisar slide dengan thumbnail dan penanda slide aktif, lompat ke slide 12.
- **LKM nyata:** murid hanya melihat varian murid (lembar kerja kosong), guru melihat varian guru
  (lembar yang sama dengan **"Answer Key"** dan jawaban merah); judul pembaca memuat subtitle "Versi murid"
  atau "Versi guru"; LKM yang hanya ada untuk guru menampilkan "Versi murid belum tersedia." pada murid,
  dan yang hanya untuk murid menampilkan "Versi guru belum tersedia." pada guru, tanpa pernah menukar varian.
- **Lab:** kelima mode tampil dan dapat dipilih (Intro, Measure, Two Sources, Reflection, Air Pressure);
  mulai dalam keadaan dijeda; Mulai → "Simulasi berjalan", tombol menjadi Jeda; ganti mode mengatur ulang ke
  dijeda; pindah tab dan kembali melanjutkan visual tetapi suara tetap mati; ke latar belakang lalu kembali
  membuat simulasi **dijeda**, tidak berjalan sendiri. Two Sources diverifikasi lewat pohon aksesibilitas
  (tanpa tangkapan layar).
- **Responsif:** lanskap pada layar hasil tanpa overflow; teks sistem 200% pada layar hasil tanpa
  overflow.
- **Stabilitas:** logcat seluruh sesi: 0 `FATAL EXCEPTION`, 0 ANR untuk `com.example.app`.

## Bug yang ditemukan lewat E2E (sudah diperbaiki dan diuji ulang)

| # | Temuan di perangkat | Perbaikan | Uji pelindung |
|---|---|---|---|
| 1 | Tombol "Mulai Latihan" separuh tertutup bilah navigasi | tombol disematkan di bawah | `tombol Mulai Latihan tersemat…` |
| 2 | Kuis berjalan di dalam tab; bilah navigasi terlihat dan murid dapat pindah tab saat timer berjalan | kuis, hasil, dan tinjauan dibuka di navigator akar (layar penuh) | `kuis layar penuh…` |
| 3 | Timer perkenalan 2,2 detik dimulai sebelum frame pertama, pada start dingin murid hanya melihat ±1 detik merek | timer dimulai pada frame pertama | `perkenalan merek…` |
| 4 | Kartu murid di bawah lipatan layar pada ponsel biasa | kartu peran horizontal pada lebar sempit | `ponsel potret: kedua tombol peran terlihat…` |
| 5 | Setelah keluar-masuk saat terkunci: tombol tetap nonaktif tanpa penjelasan dan tidak pulih sendiri | pesan dan hitung mundur muncul saat masuk; pulih otomatis; pesan galat lama hilang saat mengetik | `masuk kembali saat masih terkunci…`, `mengetik kembali…` |
| 6 | (uji widget, bukan perangkat) ubin statistik hasil meluap pada teks besar | ubin menyesuaikan isi | `…tanpa overflow (…)` |

## Keterbatasan dan yang belum diuji di perangkat

- **Bunyi tidak dapat dinilai.** Emulator dijalankan tanpa audio; Appium tidak mengukur keterdengaran.
  Pemicu, mute, latar belakang, dan kegagalan diuji lewat `FakeSfxEngine` (`test/unit/sfx_test.dart`,
  `role_flow_test`, `questions_flow_test`). **Uji dengar manual wajib** (lihat `docs/pengujian.md`).
- Belum dijalankan di perangkat: jeda timer kuis saat aplikasi ke latar belakang (diuji lewat widget
  dan unit dengan jam palsu), layar tablet (diuji lewat widget 768×1024 dan 1280×800), "kurangi animasi",
  konfigurasi kode guru yang hilang, manifest rusak, dan perangkat fisik.
- Rotasi dan teks besar hanya dicontohkan pada layar hasil; layar lain diuji lewat uji widget.
- Hasil E2E diperoleh pada emulator dengan GPU perangkat lunak; performa dan jank belum diukur.
- Materi uji memakai berkas TeachEngineering (© Regents of the University of Colorado). Berkas hanya
  dipakai pada build demo di luar repositori, tidak di-commit. Lisensi perlu dipastikan sebelum
  dipakai dalam distribusi.
