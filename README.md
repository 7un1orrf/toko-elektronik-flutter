# Toko Elektronik — Proyek UTS & UAS Pemrograman IV

Aplikasi Flutter toko elektronik (data dummy) dengan 5 menu wajib:
**Splash → Login → Register → Home → Profile**, saling terhubung lewat `Navigator` / named routes.

## Cara menjalankan (WAJIB, sesuai Soal 2 & 3)

Zip ini hanya berisi kode (`lib/`, `pubspec.yaml`, `test/`). Folder platform (android/ios/dll.)
dan **package name** dibuat oleh perintah `flutter create`.

1. Ekstrak zip ini ke dalam folder **"Project UTS dan UAS"**, sehingga hasilnya:
   `Project UTS dan UAS/toko_elektronik/`
2. Buka terminal di dalam folder `toko_elektronik`, lalu jalankan
   (ganti `<nama>` = nama depanmu huruf kecil, `<npm>` = NPM-mu):

   ```bash
   flutter create --org com.<nama><npm> --project-name toko_elektronik .
   flutter pub get
   flutter run
   ```

   Contoh untuk Budi, NPM 2224510089:
   `flutter create --org com.budi2224510089 --project-name toko_elektronik .`
   → applicationId: `com.budi2224510089.toko_elektronik`

3. Jika nama ide aplikasi yang kamu daftarkan di spreadsheet berbeda dari `toko_elektronik`,
   ganti `name:` di `pubspec.yaml`, ganti `package:toko_elektronik/` di `test/widget_test.dart`,
   dan pakai nama itu di `--project-name`.

## Akun demo
- Email: `junior@email.com` — Password: `123456`
- Akun baru dari halaman Register tersimpan di memori (hilang saat aplikasi ditutup).

## Struktur
```
lib/
├── main.dart                 # tema + daftar route
├── data/dummy_data.dart      # produk dummy, AuthService dummy, format Rupiah
└── screens/
    ├── splash_screen.dart
    ├── login_screen.dart
    ├── register_screen.dart
    ├── home_screen.dart      # katalog, cari, filter kategori, keranjang
    └── profile_screen.dart   # info akun, tombol Kembali & Logout
```
