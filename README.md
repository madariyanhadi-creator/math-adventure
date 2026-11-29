# Math Adventure

Game edukasi matematika offline untuk anak 5–6 tahun. Target: Samsung Galaxy Tab A11 (portrait), dipasang sebagai APK.

## Isi proyek

| Bagian | Lokasi | Isi |
|---|---|---|
| Aplikasi | `lib/app/` | Tema, router (14 layar), path aset |
| Domain (Dart murni) | `lib/domain/` | Model soal, generator, evaluator, adaptive engine, sesi level |
| Data | `lib/data/` | SQLite lokal (sqflite), repository progres, pemuat konten JSON |
| State | `lib/state/` | Riverpod: profil, level selesai, hadiah, mastery, pengaturan |
| Layar | `lib/features/` | Splash sampai Pengaturan, gameplay dan 5 tipe interaksi |
| Konten | `assets/content/` | `levels.json` dan `level_01.json` … `level_10.json` |
| Aset | `assets/images/`, `assets/fonts/` | Gambar dari paket aset v1, font Baloo 2 dan Nunito (OFL) |
| Tes | `test/` | Generator, adaptive engine, sesi level, database |
| Alat | `tool/` | Validator konten, penyesuaian AndroidManifest |

Catatan teknis: rencana awal memakai Drift. Di kode ini dipakai **sqflite** agar tidak butuh code generation; skemanya tetap sama dengan rencana.

## Menjalankan pertama kali

Butuh Flutter (stable terbaru) dan Android SDK di laptop. Cek dengan `flutter doctor`.

```bash
cd math_adventure

# 1. Buat folder android/ (lib/ dan aset tidak akan tertimpa)
flutter create --platforms=android --org id.visuelproject .

# 2. Nama aplikasi, layar portrait, dan izin mesin suara (TTS) di Android 11+
python3 tool/setup_android.py

# 3. Paket
flutter pub get

# 4. Cek kode dan tes
flutter analyze
flutter test
python3 tool/validate_content.py

# 5. Jalankan di tablet yang tersambung USB (USB debugging aktif)
flutter run
```

## Build APK untuk tablet

```bash
flutter build apk --release --split-per-abi
# hasil: build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Galaxy Tab A11 memakai prosesor arm64, jadi pakai file `app-arm64-v8a-release.apk`.

**Cara memasang:**

- **Lewat kabel:** `adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`.
- **Tanpa kabel:** kirim file APK ke tablet lewat Google Drive atau USB, buka di tablet, lalu izinkan "Install unknown apps" untuk aplikasi yang membukanya.

**Tanda tangan APK:** build release memakai kunci debug dari laptop ini. Selama APK selalu dibuild dari laptop yang sama, update bisa dipasang di atas versi lama tanpa progres anak hilang. Kalau nanti pindah laptop, buat keystore rilis sendiri sesuai panduan resmi Flutter, simpan di dua tempat, dan pakai kunci itu untuk semua build berikutnya.

**Instruksi suara:** game memakai suara Bahasa Indonesia bawaan Android. Pastikan di tablet: Pengaturan › Manajemen umum › Text-to-speech › mesin Google › Bahasa Indonesia sudah diunduh, supaya suara berjalan tanpa internet.

## Aturan game yang sudah diterapkan

- 5 slot soal per level, level selesai bila 4 slot benar dalam maksimal 3 percobaan.
- Keliru pertama: "coba lagi". Keliru kedua: petunjuk visual otomatis. Keliru ketiga: jawaban ditunjukkan dengan lembut, lalu soal remedial yang lebih mudah (tidak dihitung slot, maksimal 3 per sesi).
- Adaptive engine berbasis aturan: 2 jawaban mandiri berturut-turut naik satu tingkat, 2 jawaban dibantu atau belum berhasil turun satu tingkat, tidak pernah melompat dua tingkat. Ambang ada di `AdaptiveConfig`.
- Mastery per topik dari 5 jawaban terakhir. Dikuasai butuh 4 jawaban mandiri, 2 di medium ke atas, dari 2 sesi berbeda.
- Level 9 dan 10 menarik soal dari semua topik, lebih sering dari topik yang paling lemah.
- Hadiah tidak pernah hilang: memainkan ulang level tidak memberi hadiah ganda, tapi tetap memperbarui mastery.
- Pojok Orang Tua dijaga kode acak yang ditulis dalam kata ("tujuh, dua, sembilan").

## Konten soal

Template ada di `assets/content/level_XX.json`. Setiap template punya parameter per tingkat kesulitan (`easy`, `medium`, `advanced`); generator mengisi angka secara acak tapi tetap dalam batas parameter. Setelah mengubah konten, jalankan:

```bash
python3 tool/validate_content.py   # aturan kurikulum dan jumlah variasi
flutter test test/generator_test.dart   # setiap template x 300 seed
```

## Checklist uji di tablet

- [ ] Pertama buka: Splash, Onboarding 3 slide, Pilih Karakter, isi nama, lalu masuk Home.
- [ ] Tutup aplikasi lalu buka lagi: langsung ke Home, nama dan karakter tetap.
- [ ] Mainkan level 1 sampai selesai: muncul Misi Selesai, 3 hadiah, level 2 terbuka di peta.
- [ ] Jawab salah 1×, 2×, dan 3×: muncul "coba lagi", lalu petunjuk, lalu jawaban ditunjukkan.
- [ ] Tombol Jeda dan tombol Kembali Android: muncul "Istirahat dulu?", bisa ke peta.
- [ ] Mode pesawat: semua level, suara, dan sertifikat tetap jalan.
- [ ] Buku Stiker: stiker level yang selesai muncul, sisanya siluet.
- [ ] Pojok Orang Tua: kode salah ditolak, kode benar membuka dasbor; progres per topik dan durasi bermain terisi.
- [ ] Reset progres: dua konfirmasi, lalu bintang dan stiker hilang, profil tetap.
- [ ] Drag and drop di level 2: benda bisa diseret dan juga diketuk untuk masuk keranjang.
- [ ] Teks dan tombol tidak terpotong di layar 8,7 inci.
