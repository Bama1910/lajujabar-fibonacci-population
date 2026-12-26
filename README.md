# LajuJabar — Fibonacci vs. penduduk Jawa Barat

Aplikasi Flutter (Android) yang membandingkan **kurva Fibonacci terskala** dengan data
penduduk Jawa Barat dari BPS, lalu memakai model itu untuk proyeksi ilustratif dan
pengecekan penduduk per tahun.

> Ini adalah studi kasus / tugas besar, bukan alat peramalan resmi. Angka 2027 ke atas
> adalah keluaran model, bukan proyeksi BPS, dan bukan klaim bahwa barisan Fibonacci
> "menentukan" jumlah penduduk.

## Fitur

- **Animasi pembuka** (±2,9 detik, sekali saat aplikasi dibuka) — logo, kurva
  pertumbuhan, dan wordmark LajuJabar, digambar dengan `CustomPainter`; CSV dimuat
  bersamaan di belakangnya. Durasi diatur lewat konstanta di
  `lib/screens/splash_screen.dart`.
- **Tab Model** — dashboard gelap berisi:
  - *Pengaturan model*: pilihan cakupan data (label dan rentang tahun mengikuti isi CSV),
    slider **tahun per suku Fibonacci (L)**, slider **indeks awal n₀**, pengatur
    **proyeksi sampai tahun** (2027–2050), tombol **Cocokkan otomatis** dan **Reset**,
    serta sakelar pembanding eksponensial.
  - *Cek tahun*: masukkan tahun 2000–2050 (default 2027). Tahun yang punya titik data
    mengembalikan angka BPS persis; tahun di antara dua titik memakai interpolasi linear
    yang ditandai jelas; tahun di luar jangkauan data memakai proyeksi model. Dilengkapi
    chip cepat 2020, tahun data aktif terakhir, dan 2027.
  - *Kurva*: grafik interaktif (ketuk untuk memilih tahun) berisi data BPS, kurva
    Fibonacci, dan regresi eksponensial, plus kartu metrik RMSE, MAPE, laju setara
    φ/langkah, dan laju regresi eksponensial.
- **Tab Algoritma** — dua implementasi Fibonacci yang benar-benar dijalankan:
  - `fibonacciRecursive(int n)` — rekursif naif tanpa memoization, `O(2ⁿ)`.
  - `fibonacciIterative(int n)` — satu putaran, `O(n)` waktu dan `O(1)` ruang.
  - Pengukuran waktu dan benchmark (n = 10, 15, 20, 25, 30) dijalankan di isolate
    terpisah lewat `compute()` agar UI tidak tersendat.
  - Pohon panggilan `fib(5)`, rumus jumlah panggilan `C(n) = 2·F(n+1) − 1`, dan
    penjelasan kompleksitas.
- **Tab Data** — tabel penduduk, ringkasan data aktif, asal angka, semua rumus, dan
  batas interpretasi.

## Data penduduk

Sumber: **BPS — Proyeksi Penduduk Kabupaten/Kota Jawa Barat 2010–2020 (SP2010)** untuk
tahun 2010–2020 dan **BPS — Proyeksi Penduduk Kabupaten/Kota Jawa Barat Hasil SP2020**
untuk tahun 2021–2025. Angka yang dipakai adalah baris agregat `Provinsi Jawa Barat`
(satu nilai per tahun), bukan per kabupaten/kota. Data dibundel di:

```
assets/data/penduduk_jabar.csv
```

| tahun | jumlah_jiwa | jenis    | dasar publikasi        |
|------:|------------:|----------|------------------------|
| 2010  | 43.227.107  | Proyeksi | SP2010                 |
| 2011  | 43.938.796  | Proyeksi | SP2010                 |
| 2012  | 44.643.586  | Proyeksi | SP2010                 |
| 2013  | 45.340.799  | Proyeksi | SP2010                 |
| 2014  | 46.029.668  | Proyeksi | SP2010                 |
| 2015  | 46.709.569  | Proyeksi | SP2010                 |
| 2016  | 47.379.389  | Proyeksi | SP2010                 |
| 2017  | 48.037.827  | Proyeksi | SP2010                 |
| 2018  | 48.683.861  | Proyeksi | SP2010                 |
| 2019  | 49.316.712  | Proyeksi | SP2010                 |
| 2020  | 49.935.858  | Proyeksi | SP2010                 |
| 2021  | 48.738.810  | Proyeksi | Hasil SP2020           |
| 2022  | 49.306.780  | Proyeksi | Hasil SP2020           |
| 2023  | 49.860.330  | Proyeksi | Hasil SP2020           |
| 2024  | 50.345.190  | Proyeksi | Hasil SP2020           |
| 2025  | 50.759.000  | Proyeksi | Hasil SP2020           |

Catatan penting:

- **Seluruh baris bertanda `Proyeksi`**, bukan hasil sensus baru. Karena dasar
  penghitungannya berubah dari SP2010 ke Hasil SP2020, ada penyesuaian turun antara
  2020 dan 2021; ini tercatat jujur di tab Data dan memengaruhi kecocokan kurva.
- Karena tidak ada titik `Sensus`/`SUPAS`, mode kedua ("Tanpa sensus") memakai seluruh
  data yang sama. Bila CSV diganti dengan data yang memuat titik Sensus/SUPAS, mode itu
  otomatis memisahkan keduanya.

### Mengganti data

Cukup ganti isi `assets/data/penduduk_jabar.csv` dengan kolom yang sama
(`tahun,jumlah_jiwa,jenis,sumber`; `jenis` harus `Sensus`, `SUPAS`, atau `Proyeksi`;
`jumlah_jiwa` boleh berupa angka polos seperti `48274162` atau memakai pemisah ribuan
titik seperti `"48.274.162"`), lalu build ulang aplikasi. Label rentang tahun di UI
mengikuti isi CSV secara otomatis.

## Model

- Indeks waktu: `n(t) = n₀ + (t − 2000) / L`
- Fibonacci kontinu: `G(n) = (φⁿ − |ψ|ⁿ cos(πn)) / √5`, dengan `φ = (1+√5)/2`,
  `ψ = (1−√5)/2`. Untuk `n` bulat, `G(n) = F(n)`.
- Skala: `k = exp(mean(ln Pᵢ − ln G(nᵢ)))`, estimasi `P_Fib(t) = k · G(n(t))`.
- Regresi eksponensial: kuadrat terkecil pada `ln P = a + b·(t − 2000)`.
- Pencocokan otomatis: grid search `n₀ ∈ [1,00; 4,00]` (langkah 0,05) dan
  `L ∈ [20,0; 55,0]` (langkah 0,1) yang meminimalkan MAPE.

Hasil pada data 2010–2025:

| Model                | Parameter                         | RMSE     | MAPE    | Laju/tahun | 2027 (ilustratif) | 2035 (ilustratif) |
|----------------------|-----------------------------------|---------:|--------:|-----------:|------------------:|------------------:|
| Fibonacci terskala   | n₀ = 2,55; L = 49,2; k ≈ 24,90 jt | 554.785  | 1,001%  | 0,978%     | 51,85 juta        | 55,07 juta        |
| Regresi eksponensial | b ≈ 0,010319                      | 638.866  | 1,205%  | 1,037%     | 52,48 juta        | 57,00 juta        |

## Menjalankan

Butuh Flutter 3.50+ (Dart 3.14+) dan Android SDK.

```powershell
flutter pub get
flutter run                 # ke perangkat / emulator
flutter test                # 61 unit + widget test
flutter analyze
flutter build apk --release # hasil: build\app\outputs\flutter-apk\app-release.apk
```

Proyek ini memakai paket `material_ui` (Material untuk Flutter 3.47+) dan tidak
bergantung pada paket state-management atau grafik pihak ketiga; grafik digambar dengan
`CustomPainter`.

## Struktur

```
lib/
  main.dart, app.dart
  algorithms/   fibonacci.dart, fibonacci_benchmark.dart
  core/         theme.dart, formatters.dart
  data/         population_point.dart, population_csv.dart
  logic/        population_model.dart
  state/        app_controller.dart
  screens/      splash_screen.dart, home_shell.dart, model_page.dart,
                algorithms_page.dart, data_page.dart
  widgets/      common.dart, settings_card.dart, year_lookup_card.dart,
                curve_card.dart, curve_chart.dart
assets/
  data/penduduk_jabar.csv
  fonts/ (Plus Jakarta Sans, JetBrains Mono — lisensi OFL)
```
