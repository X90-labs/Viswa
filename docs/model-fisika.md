# Model fisika dan batasannya

Semua model berada di `lib/features/virtual_lab/physics` (Dart murni) dan diuji di `test/unit`.
Cepat rambat bunyi tetap `v = 343 m/s` (udara ±20 °C). Nilai yang ditampilkan di layar selalu
nilai fisik; hanya animasinya yang diperlambat.

## Waktu dan perlambatan

Bunyi 100–2000 Hz terlalu cepat untuk dilihat, jadi animasi diperlambat ×1000 (×2000 dan
×4000 pada pilihan kecepatan 0,5× dan 0,25×). Fisika dihitung pada waktu fisik
`t = waktu dinding / faktor perlambatan`, dengan langkah per frame dibatasi 100 ms waktu
dinding. Tombol Langkah memajukan waktu fisik sebesar T/4 saat dijeda.

## Rentang parameter

| Parameter | Rentang | Langkah | Bawaan |
|---|---|---|---|
| Frekuensi f | 100–2000 Hz | 10 Hz | 440 Hz |
| Amplitudo A | 0–100 % | 1 % | 50 % |
| Jarak sumber d | 0,2–3,0 m | 0,05 m | 1,0 m |
| Fase relatif φ | 0–360° | 5° | 0° |
| Jarak dinding | 0,5–3,0 m | 0,05 m | 2,0 m |
| Sudut dinding | −45° sampai 45° | 1° | 0° |
| Koefisien pantul R | 0–100 % | 1 % | 100 % |
| Penanda jarak, probe | 0–4 m | 0,01 m | — |

Nilai di luar rentang (misalnya dari seret di tepi kanvas) dijepit ke batas dan pengguna diberi
pemberitahuan "Nilai disesuaikan ke rentang yang valid."

## Intro

- `T = 1/f`, `λ = v/f`, `ω = 2πf`, `k = 2π/λ`, `y(x,t) = A·sin(kx − ωt + φ)` pada sumbu 0–4 m.
- Kanvas menandai λ di antara dua puncak berurutan.
- Batasan: kurva sinus menggambarkan sifat gelombang, bukan gerak melintang partikel udara.
  Bunyi di udara longitudinal (lihat Air Pressure). Amplitudo bersifat relatif, bukan
  tingkat kenyaringan dalam dB.

## Measure

- Kanvas gelombang (0–4 m) dan grafik y terhadap waktu di titik pengamatan x = 1,0 m dengan
  jendela tiga periode.
- Pengguna menempatkan dua penanda jarak dan dua penanda waktu (seret di kanvas atau slider).
  Opsi "Tempel ke puncak" memindahkan penanda ke puncak terdekat model.
- `λ_obs = |x₂ − x₁|`, `T_obs = |t₂ − t₁|`, `f_obs = 1/T_obs`, `v_obs = λ_obs/T_obs`.
- Ketidakpastian: satu piksel kanvas dikonversi ke meter atau detik;
  `δv/v = √((δλ/λ)² + (δT/T)²)`. Maksimal 8 pengukuran dicatat (hanya selama sesi).
- Batasan: data berasal dari model ideal tanpa derau, redaman, atau ketidakpastian alat.

## Two Sources

- Dunia 5 m × 4 m (x −2,5…2,5, y −2…2). S₁ di (−d/2, 0), S₂ di (d/2, 0).
- `p(x,y,t) = Σ Aᵢ·g(rᵢ)·sin(kᵢrᵢ − ωᵢt + φᵢ)`, dengan `g(r) = 1` (bawaan) atau
  `1/√(1 + r)` bila peredaman jarak diaktifkan.
- Peta warna: biru = tekanan di atas setimbang (+), oranye-pasir = di bawah (−), putih = 0.
  Skala penuh = kedua sumber 100 % dan sefase (nilai 2,0), dengan koreksi gamma 0,6 agar
  pola tetap terlihat pada amplitudo kecil.
- Garis simpul digambar sebagai hiperbola analitik: konstruktif `k(r₂ − r₁) + φ = 2πn` (●),
  destruktif `= (2n+1)π` (✕). Garis hanya tampil bila f₁ = f₂.
- Pendengar dapat diseret; layar menampilkan r₁, r₂, Δr, dan jenis interferensi.
  Melepas tautan frekuensi menghasilkan pelayangan (f₁ ≠ f₂).
- Batasan: dua sumber titik ideal di bidang 2D, tanpa pantulan ruang dan serapan. Warna
  diinterpolasi antar titik mesh sehingga titik simpul tampak sedikit keabu-abuan, bukan putih
  murni.

## Reflection

- Sumber di (0, 0); dinding datar sepanjang 3,6 m (±1,8 m dari pusatnya) pada jarak dan sudut
  yang diatur. Ruang dunia x −0,5…4, y −2…2.
- Metode sumber bayangan: S′ = pencerminan sumber terhadap garis dinding. Lintasan spekular
  ke penerima R adalah garis S′R yang memotong dinding; `θ_datang = θ_pantul` terhadap normal,
  panjang lintasan `|S′R|`, waktu tiba `|S′R|/v`.
- Mode Kontinu: muka gelombang (puncak) digambar setiap λ; gelombang datang dari S hanya di
  sisi sumber, gelombang pantul (garis putus-putus) dari S′ hanya di daerah yang benar-benar
  dijangkau pantulan dinding. Intensitas pantul mengikuti koefisien R.
- Mode Pulsa: tombol Kirim Pulsa melepas satu gangguan; maksimal 6 pulsa aktif.
- Penerima yang diseret ke balik dinding dikembalikan ke sisi sumber dengan pemberitahuan.
  Bila tidak ada lintasan spekular (titik potong di luar dinding), layar menyatakannya.
- Tambahan di luar spesifikasi awal: penerima yang dapat diseret dan slider frekuensi
  (untuk λ pada muka gelombang). Mode ini tidak memakai suara.
- Batasan: pemantulan spekular ideal pada dinding datar; difraksi, serapan bergantung
  frekuensi, dan permukaan kasar tidak dimodelkan.

## Air Pressure

- Tabung 4 m, partikel ditata 150 kolom × 4 baris.
- Simpangan `ξ(x,t) = A_ξ·sin(kx − ωt)` dengan `A_ξ = A·0,8/k` (regangan maksimum 0,8 pada
  A = 100 %). Tekanan relatif `p/p_max = −(∂ξ/∂x)/0,8 ∝ −cos(kx − ωt)`, sehingga tekanan
  berbeda fase 90° dengan simpangan.
- Pita warna di bawah tabung: biru + kompresi, oranye − rarefaksi, dengan simbol +/− sebagai
  penanda non-warna. Delapan partikel penanda menunjukkan getaran di sekitar posisi
  setimbangnya; lintasan partikel dapat ditampilkan.
- Probe dapat diseret; grafik menampilkan tekanan relatif di probe terhadap waktu dan nilainya
  di judul grafik serta di kartu Teramati.
- Batasan: simpangan diperbesar jauh dari kenyataan agar terlihat; nilai tekanan relatif
  terhadap tekanan setimbang, bukan tekanan absolut; bukan simulasi termodinamika gas.

## Suara

Nada sinus dari `flutter_soloud` pada frekuensi model (Intro, Measure, Air Pressure: satu
nada; Two Sources: dua nada f₁ dan f₂, sehingga pelayangan terdengar bila berbeda).
Kenyaringan dibatasi (volume master 0,35) dan bukan representasi tingkat tekanan bunyi nyata.
