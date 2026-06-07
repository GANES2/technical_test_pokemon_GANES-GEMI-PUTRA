# Pokemon Explorer

Aplikasi Flutter untuk technical test Mobile Developer SEAL Batch 2 2026.
Aplikasi mengambil data dari PokeAPI dan menampilkan list Pokemon dari array
`results`.

## Fitur Utama

- Mengambil data dari `https://pokeapi.co/api/v2/pokemon/`.
- Menampilkan data dengan format:
  - `Name: Nama Pokemon`
  - `Detail URL: URL detail Pokemon`
- List dapat di-scroll menggunakan `ListView`.
- Pull to refresh untuk memuat ulang data.
- Infinite loading sederhana ketika user scroll mendekati akhir list.
- Search lokal berdasarkan nama atau URL yang sudah dimuat.
- Tap item untuk membuka detail tambahan dari URL Pokemon, seperti gambar,
  tipe, tinggi, dan berat.
- State UI untuk loading, error, empty result, dan retry.

## Teknologi

- Dart
- Flutter
- Package `http`
- PokeAPI

## Cara Menjalankan

```bash
flutter pub get
flutter run
```

## Cara Mengecek

```bash
flutter analyze
flutter test
```

## Catatan

Permission internet Android sudah ditambahkan di
`android/app/src/main/AndroidManifest.xml` agar request API dapat berjalan di
device atau emulator Android.
