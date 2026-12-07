# eaTS · Masuk dan daftar dengan Google

Modul Flutter untuk tiga peran publik di eaTS. Font Plus Jakarta Sans dan logo disertakan sebagai aset lokal. Jalur tercepat untuk mencoba aplikasi ini adalah Chrome. Panduan berikut juga menjelaskan cara memasangnya ke repo eaTS-B6.

## 1. Siapkan backend

1. Pakai proyek Supabase tim yang sudah memiliki `public.profiles` dan trigger `on_auth_user_created`. Lewati migrasi `eats_profiles` dari ZIP versi awal. Buka SQL Editor. Jalankan seluruh isi `supabase/migrations/20261123000000_google_profile_roles.sql` satu kali. Jika tim menggunakan Supabase CLI, letakkan migrasi di folder migrasi repo dan gunakan alur migrasi tim.
2. Di pengaturan Authentication, aktifkan provider Google. Salin callback URL yang ditampilkan Supabase.
3. Di Google Cloud, siapkan OAuth consent screen dan OAuth client bertipe **Web application**. Tambahkan callback Supabase di **Authorized redirect URIs**. Untuk mode Testing, tambahkan alamat Google anggota tim sebagai test user.
4. Masukkan Client ID dan Client Secret dari Google di pengaturan provider Google pada Supabase, lalu simpan. Client secret hanya diisi di dashboard backend.
5. Di **Authentication → URL Configuration**, tambahkan `http://localhost:3000/` ke Redirect URLs untuk Chrome. Saat deploy, tambahkan URL aplikasi yang sebenarnya dan atur Site URL produksi. URL ini adalah tujuan kembali ke aplikasi setelah Supabase menyelesaikan login.
6. Izinkan pendaftaran pengguna baru di Supabase. Bila proyek khusus eaTS memang hanya melayani Google, matikan provider autentikasi lain yang aktif setelah mengecek kebutuhan aplikasi lain pada proyek yang sama.

Migrasi mengaktifkan Row Level Security (RLS) pada `public.profiles`. Pengguna yang login dapat membaca profil sendiri dan mengubah nama serta nomor teleponnya. Jika fitur tim menampilkan profil lintas akun, cek kebutuhan aksesnya sebelum menjalankan migrasi pada database bersama.

## 2. Jalankan sebagai aplikasi web terpisah

Buka PowerShell di folder hasil ekstraksi yang berisi pubspec.yaml. Ganti nilai contoh dengan Project URL dan publishable key Supabase tim.

```powershell
flutter pub get
flutter analyze
flutter run -d chrome --web-port 3000 --dart-define=SUPABASE_URL=https://PROJECT_REF.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_CONTOH
```

## 3. Pasang ke proyek eaTS-B6 yang sudah ada

- Salin `lib/eats_auth.dart` dan isi folder `assets/` ke lokasi yang sama di repo. Gabungkan deklarasi assets dan fonts dari pubspec.yaml paket ini ke bagian flutter di pubspec.yaml tim.
- Pastikan dependencies memuat `supabase_flutter` dan `shared_preferences` sesuai pubspec paket. Jalankan `flutter pub get`.
- Di main.dart tim, tambahkan `import 'eats_auth.dart';`. Pertahankan inisialisasi Supabase yang sudah berjalan, dengan parameter `publishableKey`. Setelah initialize selesai, panggil `runApp(const EatsAuthApp());`.
- Jika MaterialApp tim sudah mempunyai rute atau tema lain, gunakan `home: const EatsAuthGate()` di MaterialApp tersebut dan tetapkan `fontFamily: 'Plus Jakarta Sans'` pada ThemeData. Layar terakhir modul menampilkan profil. Tempat untuk menyambung ke beranda tiap peran ada pada cabang profil tersimpan di `_AccountState.build`.
- Untuk Chrome, jalankan di port 3000 agar callback sesuai konfigurasi. Pertahankan cara tim memasok URL dan key bila sudah dikonfigurasi sebelumnya.

## 4. Kembali dari Google di Android atau iOS

Modul memakai browser OAuth dengan callback `id.eats.app://login-callback/`. Tambahkan URL persis ini ke daftar Redirect URLs Supabase. Gunakan scheme unik milik tim jika sudah ada, lalu sesuaikan juga redirectTo di eats_auth.dart.

**Android** — di dalam activity utama pada android/app/src/main/AndroidManifest.xml tambahkan filter berikut. Pastikan manifest aplikasi release memiliki izin android.permission.INTERNET. Untuk Flutter yang juga mengaktifkan penanganan deep link bawaan, set metadata flutter_deeplinking_enabled ke false pada activity agar callback ditangani plugin app_links yang dipakai supabase_flutter.

```xml
<intent-filter>
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <data android:scheme="id.eats.app" android:host="login-callback" />
</intent-filter>
```

**iOS** — daftarkan scheme `id.eats.app` pada CFBundleURLTypes → CFBundleURLSchemes di ios/Runner/Info.plist. Bila handler bawaan Flutter aktif, atur FlutterDeepLinkingEnabled ke false agar app_links menerima callback. Gabungkan dengan konfigurasi deep link tim yang sudah ada.

## 5. Cek alur dengan akun tim

| Skenario | Hasil |
| --- | --- |
| Pilih Kurir → Lanjutkan → Daftar → Daftar dengan Google | Setelah kembali, Kurir terpilih di konfirmasi. Tekan Konfirmasi peran untuk menyimpan pilihan. |
| Keluar, lalu masuk lagi sebagai Kurir | Akun langsung melihat profil Kurir. |
| Pilih Penjual dengan akun Kurir yang sama | Aplikasi menawarkan lanjut sebagai Kurir atau memilih akun Google lain. |
| Akun Google baru masuk dari halaman login | Trigger membuat profil dan aplikasi meminta konfirmasi peran. |
| Muat ulang setelah berhasil masuk | Sesi Supabase dan profil yang tersimpan digunakan kembali. |

Satu akun memiliki satu peran eaTS. Trigger `on_auth_user_created` membuat baris di `public.profiles` dengan ID dari `auth.users`. Flutter menampilkan Pembeli, Penjual, dan Kurir. Database menyimpan `buyer`, `seller`, dan `courier`. Akun Google yang dibuat setelah migrasi mengonfirmasi perannya sekali. Profil yang sudah ada sebelum migrasi dianggap selesai dan menggunakan peran yang sudah tersimpan. Untuk menguji konfirmasi pertama, gunakan akun Google uji yang belum terdaftar di proyek Supabase tim.

[Dokumentasi konfigurasi Google OAuth](https://supabase.com/docs/guides/auth/social-login/auth-google)
