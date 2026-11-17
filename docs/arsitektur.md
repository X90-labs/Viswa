# Arsitektur VISWA

## Prinsip

- Satu aplikasi Flutter native. Simulasi digambar dengan `CustomPainter`; tidak ada WebView,
  iframe, atau simulasi daring. `test/unit/architecture_guard_test.dart` memeriksa hal ini
  secara otomatis, bersama larangan warna mentah di luar `lib/core/design`, larangan akses
  jaringan, larangan penyimpanan jawaban/akun/skor, dan larangan komentar di kode.
- Tanpa kerangka state tambahan. State memakai `ChangeNotifier`, `ListenableBuilder`, dan
  `InheritedWidget` bawaan Flutter.
- Dependensi runtime hanya `flutter`, `flutter_localizations`, dan `flutter_soloud`.
- Semua teks dan penjelasan untuk pengguna berbahasa Indonesia. Kode ditulis tanpa komentar;
  penjelasan teknis ada di dokumen ini.

## Lapisan

| Lapisan | Lokasi | Isi | Boleh bergantung pada |
|---|---|---|---|
| Domain | `features/*/domain` | model data, rentang parameter, parser JSON + validasi | Dart murni |
| Fisika | `virtual_lab/physics` | gelombang, interferensi, pemantulan, tekanan, pengukuran | Dart murni |
| Engine | `virtual_lab/engine` | `SimulationClock`, `ExperimentController`, `AudioEngine` | domain, fisika, Flutter |
| Rendering | `virtual_lab/rendering` | painter per mode, `WorldView`, palet ilmiah | fisika, desain |
| Presentasi | `features/*/presentation`, `virtual_lab/widgets` | layar dan komponen | semua di atas |
| Data | `features/*/data` | repositori aset dengan cache | domain, `AssetBundle` |

Lapisan domain dan fisika tidak mengimpor Flutter maupun `dart:ui`; uji arsitektur menjaganya.

## Aplikasi dan navigasi

- `ViswaApp` membuat `AppServices` (bundle aset, `AssetCatalog`, repositori materi dan soal,
  sesi soal, pabrik mesin suara) lalu menyediakannya lewat `AppScope`.
- `SplashGate` menjalankan `AppInitializer`: membaca daftar aset (wajib), lalu memuat awal
  manifest materi dan bank soal (kegagalan di sini hanya menjadi peringatan). Splash tampil
  minimal 600 ms dan gagal terkendali setelah 8 detik dengan tombol Coba Lagi dan detail galat.
  Logo dipramuat saat splash dimulai.
- `AppShell` punya empat tujuan: Beranda, Virtual Lab, Materi, Bank Soal. Tiap tujuan memiliki
  `Navigator` sendiri di dalam `IndexedStack`, sehingga posisi dan state tiap tab bertahan.
  Lebar < 600 dp memakai `NavigationBar`; ≥ 600 dp memakai `NavigationRail` (diperluas mulai
  840 dp). Tombol back Android menutup halaman di dalam tab dulu, lalu kembali ke Beranda; dari
  Beranda tombol back menutup aplikasi.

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

- Antarmuka `AudioEngine`; implementasi `SoLoudAudioEngine` memakai `flutter_soloud`
  (`WaveForm.sin`). Mesin diinisialisasi saat tombol suara pertama kali ditekan.
- Volume master 0,35, frekuensi 100–2000 Hz, fade 40 ms saat menyala/mati.
- Nada per mode: Intro dan Air Pressure satu nada (gain mengikuti amplitudo), Measure satu
  nada, Two Sources dua nada (gain dibagi dua suara), Reflection tanpa suara.
- Bila inisialisasi gagal, tombol menjadi "Suara tidak tersedia" dan simulasi visual tetap
  berjalan.
- Uji otomatis memakai `FakeAudioEngine`. Uji integrasi di emulator memastikan status
  "Suara aktif" tercapai, tetapi keluaran bunyi tidak dinilai dengan pendengaran.

## Data dan galat

- Repositori membaca aset dengan `loadString(cache: false)` agar kegagalan tidak ikut tersimpan
  di cache bundle; hasil sukses disimpan di cache repositori.
- Parser mengumpulkan semua masalah (`DataIssue`) lalu melempar satu
  `DataValidationException`; layar menampilkan pesan yang bisa ditindaklanjuti dan detail
  teknis yang bisa dibuka.
- `AsyncContent` menampilkan skeleton, lalu konten atau galat. Batas waktu 5 detik berubah
  menjadi galat yang dapat dicoba lagi; hasil percobaan lama diabaikan.
- Bank soal yang rusak tidak menjatuhkan daftar: bank lain tetap bisa dibuka dan bank yang rusak
  menampilkan detail masalah.

## Desain

Token warna, tipografi, spacing, radius, ukuran, bayangan, breakpoint, dan motion ada di
`lib/core/design`. `test/unit/design_system_test.dart` mencocokkan nilai token dengan
spesifikasi dan menghitung kontras WCAG. `test/widget/organic_contrast_test.dart` memeriksa
bahwa setiap teks yang tergambar di atas latar organik (splash, Beranda, daftar Materi, daftar
Bank Soal) memenuhi 4,5:1 (3:1 untuk teks besar) dan logo tidak berada di atas biru pekat, pada
12 kombinasi ukuran layar dan skala teks, termasuk di setiap posisi gulir.

Di Beranda latar organik ikut bergulir bersama konten dan ruang di bawah bentuk kiri-bawah
dicadangkan, sehingga tidak ada teks atau logo yang berhenti di atas bentuk berwarna pekat.
Logo UNESA dan logo VISWA selalu tampil berdampingan lewat `BrandLockup` (UNESA di kiri,
dipisah garis tipis): 96 px di splash dan 32 px di header Beranda. Splash dan Beranda tidak
memuat teks nama universitas; nama itu tetap terbaca pembaca layar lewat label logo UNESA
("Logo Universitas Negeri Surabaya").
