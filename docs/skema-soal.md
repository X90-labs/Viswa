# Skema JSON bank soal

Bank soal berada di `assets/questions/` dan dipakai oleh fitur **Bank Soal**. Satu manifest mendaftar semua bank; setiap bank adalah satu berkas JSON.

Pemakaian per peran:

- **Murid:** kuis berwaktu. Opsi, soal, dan gambar ditampilkan; `correctOptionId` dan `explanation`
  baru dibuka di layar tinjauan setelah semua soal selesai atau habis waktu.
- **Guru:** penampil soal. Kunci dan `explanation` ditampilkan langsung, tanpa timer dan skor.

Skor murid (`jawaban benar ÷ jumlah soal × 100`) hanya dihitung dalam memori selama sesi kuis.
Aplikasi tidak menyimpan jawaban atau skor dan tidak memakai akun. Skema JSON tidak berubah
(tetap `schemaVersion` 1); durasi per soal bukan bagian dari berkas bank, melainkan konfigurasi
aplikasi: bawaan 20 detik, dapat diubah saat build dengan
`--dart-define=VISWA_QUIZ_SECONDS=<1..600>` (untuk pengujian).

## Manifest — `assets/questions/manifest.json`

```json
{
  "schemaVersion": 1,
  "banks": [
    { "id": "gelombang-bunyi", "file": "gelombang-bunyi.json", "questionCount": 8 }
  ]
}
```

| Kolom | Aturan |
|---|---|
| `schemaVersion` | wajib `1` |
| `banks[].id` | teks wajib, unik, harus sama dengan `id` di berkas bank |
| `banks[].file` | nama berkas `.json` tanpa folder (huruf, angka, `.`, `_`, `-`) |
| `banks[].questionCount` | bilangan bulat ≥ 0, harus sama dengan jumlah soal di berkas |

## Berkas bank

```json
{
  "schemaVersion": 1,
  "id": "frekuensi-amplitudo",
  "title": "Frekuensi dan Amplitudo",
  "description": "Latihan memahami frekuensi, periode, amplitudo, dan tinggi nada.",
  "questions": [
    {
      "id": "fa-001",
      "type": "single_choice",
      "topic": "frekuensi",
      "difficulty": "easy",
      "text": "Frekuensi adalah…",
      "options": [
        { "id": "a", "text": "jarak antara dua puncak berurutan" },
        { "id": "b", "text": "jumlah getaran (siklus) tiap sekon" },
        { "id": "c", "text": "simpangan terbesar dari titik setimbang" },
        { "id": "d", "text": "waktu yang dibutuhkan untuk satu getaran" }
      ],
      "correctOptionId": "b",
      "explanation": "Frekuensi menyatakan banyaknya getaran tiap sekon dengan satuan hertz (Hz)."
    }
  ]
}
```

| Kolom | Aturan |
|---|---|
| `schemaVersion` | wajib `1` |
| `id`, `title` | teks wajib |
| `description` | teks, opsional |
| `questions` | daftar dengan minimal satu soal |
| `questions[].id` | teks wajib, unik di dalam bank |
| `questions[].type` | saat ini hanya `single_choice` |
| `questions[].topic` | teks wajib (ditampilkan sebagai "Topik: …") |
| `questions[].difficulty` | `easy`, `medium`, atau `hard` (Mudah/Sedang/Sulit) |
| `questions[].text` | teks soal wajib |
| `questions[].image` | opsional; jalur aset yang harus ada di bundel |
| `questions[].options` | minimal dua opsi; `id` unik dan `text` wajib untuk tiap opsi |
| `questions[].correctOptionId` | wajib merujuk salah satu `options[].id` |
| `questions[].explanation` | teks wajib; murid melihatnya hanya pada tinjauan setelah kuis selesai, guru melihatnya langsung |

## Perilaku saat data salah

Parser mengumpulkan semua masalah sekaligus, masing-masing dengan lokasi
(misalnya `questions[3].correctOptionId: merujuk opsi yang tidak ada: e`).

- Manifest rusak: layar Bank Soal menampilkan galat dengan tombol Coba Lagi dan detail.
- Satu bank rusak atau jumlah soalnya tidak sesuai manifest: kartu bank itu ditandai tidak dapat
  dibuka beserta detail masalahnya; bank lain tetap dapat dipakai.
- Gambar soal yang gagal dimuat saat berjalan diganti peringatan; soal tetap dapat dijawab.
- Opsi pada kuis ditampilkan menurut urutan berkas dan diberi huruf A, B, C, … secara berurutan;
  pengenal semantik `quiz.answer.option_<id>` memakai `options[].id` dari berkas.

Periksa data sebelum build dengan `dart run tool/validate_assets.dart`.

## Isi saat ini

| Bank | Soal |
|---|---|
| Gelombang Bunyi (`gelombang-bunyi`) | 8 |
| Frekuensi dan Amplitudo (`frekuensi-amplitudo`) | 10 |
| Panjang Gelombang dan Cepat Rambat (`panjang-gelombang`) | 8 |
| Interferensi Bunyi (`interferensi-bunyi`) | 8 |

Ke-34 soal ini adalah **draf** yang ditulis pengembang karena spesifikasi tidak menyertakan
soal. Soal, kunci, dan penjelasan perlu ditinjau guru atau dosen pengampu sebelum dipakai.
