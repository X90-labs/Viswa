import '../domain/experiment_mode.dart';

class HelpContent {
  const HelpContent({
    required this.title,
    required this.purpose,
    required this.steps,
    required this.equations,
    required this.limitation,
    this.notes = const <String>[],
  });

  final String title;
  final String purpose;
  final List<String> steps;
  final List<String> equations;
  final List<String> notes;
  final String limitation;
}

abstract final class ModeHelp {
  static HelpContent of(ExperimentMode mode) {
    switch (mode) {
      case ExperimentMode.intro:
        return intro;
      case ExperimentMode.measure:
        return measure;
      case ExperimentMode.twoSources:
        return twoSources;
      case ExperimentMode.reflection:
        return reflection;
      case ExperimentMode.airPressure:
        return airPressure;
    }
  }

  static const HelpContent intro = HelpContent(
    title: 'Intro',
    purpose:
        'Mengenali hubungan frekuensi, amplitudo, periode, dan panjang gelombang pada gelombang bunyi.',
    steps: <String>[
      'Tekan Mulai untuk menjalankan simulasi.',
      'Geser Frekuensi (f): puncak gelombang makin rapat dan periode makin pendek.',
      'Geser Amplitudo (A): simpangan model makin besar.',
      'Bandingkan nilai pada kartu Dihitung. Nyalakan suara bila ingin mendengar nada pada frekuensi f.',
    ],
    equations: <String>[
      'T = 1 / f',
      'λ = v / f',
      'ω = 2πf',
      'k = 2π / λ',
      'y(x,t) = A · sin(kx − ωt + φ)',
    ],
    notes: <String>[
      'Animasi diperlambat agar terlihat. Nilai f, T, λ, dan v yang ditampilkan selalu nilai fisik sebenarnya.',
    ],
    limitation:
        'Kurva sinus adalah model sifat gelombang bunyi, bukan gerak melintang partikel udara sebenarnya. Bunyi di udara adalah gelombang longitudinal. Amplitudo di sini adalah ukuran relatif, bukan tingkat kenyaringan pasti.',
  );

  static const HelpContent measure = HelpContent(
    title: 'Measure',
    purpose: 'Mengukur panjang gelombang, periode, frekuensi, dan cepat rambat dari simulasi.',
    steps: <String>[
      'Jeda simulasi, lalu seret dua penanda jarak (x₁ dan x₂) ke dua puncak berurutan pada kanvas gelombang.',
      'Seret dua penanda waktu (t₁ dan t₂) ke dua puncak berurutan pada grafik di titik pengamatan.',
      'Aktifkan Tempel ke puncak bila ingin penanda otomatis tepat di puncak.',
      'Tekan Tandai untuk mencatat pengukuran, lalu bandingkan nilai Teramati dengan nilai Dihitung.',
    ],
    equations: <String>[
      'λ_obs = |x₂ − x₁|',
      'T_obs = |t₂ − t₁|',
      'f_obs = 1 / T_obs',
      'v_obs = λ_obs / T_obs',
      'δv / v = √((δλ / λ)² + (δT / T)²)',
    ],
    notes: <String>[
      'Ketidakpastian (±) diambil dari resolusi satu piksel kanvas yang dikonversi ke meter atau detik. Ketidakpastian kecepatan dirambatkan dengan rumus di atas.',
      'Nilai Teramati berasal dari posisi penanda yang Anda tempatkan, bukan angka acak.',
    ],
    limitation:
        'Pengukuran di sini dari model ideal. Laboratorium nyata punya gangguan, redaman, dan ketidakpastian alat yang tidak seluruhnya dimodelkan.',
  );

  static const HelpContent twoSources = HelpContent(
    title: 'Two Sources',
    purpose: 'Memahami superposisi dan interferensi dua sumber bunyi.',
    steps: <String>[
      'Tekan Mulai. Warna biru menandakan tekanan di atas setimbang (+), warna oranye di bawah setimbang (−).',
      'Ubah Jarak sumber (d) dan Fase relatif (φ), lalu amati garis simpul: ● konstruktif, ✕ destruktif.',
      'Seret Pendengar atau gunakan slider posisinya untuk membaca r₁, r₂, Δr, dan jenis interferensi.',
      'Lepas tautan frekuensi untuk melihat pelayangan (f₁ ≠ f₂).',
    ],
    equations: <String>[
      'p(x,y,t) = Σ Aᵢ · sin(kᵢrᵢ − ωᵢt + φᵢ)',
      'Δr = |r₁ − r₂|',
      'Konstruktif: k(r₂ − r₁) + φ = 2πn',
      'Destruktif: k(r₂ − r₁) + φ = (2n + 1)π',
    ],
    notes: <String>[
      'Warna menyatakan tekanan relatif terhadap skala penuh, yaitu kedua sumber 100% dan sefase.',
      'Peredaman jarak bawaannya mati agar pola simpul jelas. Bila diaktifkan, amplitudo diredam sebesar 1/√(1 + r).',
    ],
    limitation:
        'Model 2D sederhana tanpa pantulan ruangan dan tanpa serapan. Pola yang tampak adalah hasil penjumlahan gelombang dari dua sumber titik ideal.',
  );

  static const HelpContent reflection = HelpContent(
    title: 'Reflection',
    purpose: 'Memahami pemantulan bunyi pada dinding pemantul.',
    steps: <String>[
      'Pilih Kontinu atau Pulsa. Pada mode Pulsa, tekan Kirim Pulsa untuk melepas satu gangguan.',
      'Atur posisi dinding, orientasi dinding, dan koefisien pantul.',
      'Seret Penerima atau gunakan slider posisinya. Sudut diukur terhadap garis normal dinding.',
      'Bandingkan sudut datang dan sudut pantul pada kartu Dihitung.',
    ],
    equations: <String>[
      'θ_datang = θ_pantul (terhadap garis normal)',
      'Sumber bayangan S′ = pencerminan sumber terhadap dinding',
      'Jarak tempuh = |S′R|, waktu tiba = jarak tempuh / v',
    ],
    notes: <String>[
      'Gelombang pantul digambar sebagai gelombang dari sumber bayangan dan hanya ada di daerah yang dijangkau pantulan dari dinding.',
    ],
    limitation:
        'Pemantulan spekular ideal pada dinding datar. Difraksi, serapan frekuensi tertentu, dan permukaan kasar tidak dimodelkan.',
  );

  static const HelpContent airPressure = HelpContent(
    title: 'Air Pressure',
    purpose: 'Memahami perambatan bunyi sebagai variasi tekanan pada medium.',
    steps: <String>[
      'Tekan Mulai. Titik-titik adalah partikel udara yang hanya bergetar di sekitar posisi setimbangnya (tanda samar).',
      'Pita warna di bawah tabung: biru = kompresi (+), oranye = rarefaksi (−).',
      'Seret Probe untuk membaca tekanan relatif di satu titik.',
      'Perhatikan bahwa tekanan berbeda fase 90° dengan simpangan partikel.',
    ],
    equations: <String>['ξ(x,t) = A_ξ · sin(kx − ωt)', 'p ∝ −∂ξ/∂x ∝ cos(kx − ωt)'],
    notes: <String>[
      'Simpangan partikel digambar diperbesar agar terlihat. Pada bunyi nyata simpangannya sangat kecil.',
      'Nilai tekanan adalah relatif terhadap tekanan setimbang, bukan tekanan absolut.',
    ],
    limitation:
        'Ini model gelombang longitudinal sederhana, bukan simulasi termodinamika gas lengkap. Nilai tekanan bersifat relatif terhadap tekanan setimbang.',
  );
}
