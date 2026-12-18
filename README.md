# eaTS · Jajan Cepat, Kuliah Tepat!
 
**eaTS** (*eat at ITS*) adalah aplikasi Android pesan antar makanan untuk lingkungan Kampus ITS Sukolilo. eaTS mengumpulkan tenant kantin ITS dalam satu aplikasi. Mahasiswa bisa memesan tanpa antre, penjual mengelola menu dan pesanan secara digital, dan mahasiswa lain bisa menjadi kurir untuk mendapat penghasilan tambahan.
 
Proyek ini dikerjakan oleh Kelompok 6 untuk mata kuliah Teknologi Berkembang, Departemen Sistem Informasi ITS, 2026.
 
## Fitur
 
Aplikasi melayani tiga peran yang memakai data yang sama di Supabase.
 
**Pembeli**
- Daftar dan masuk dengan email atau akun Google, lalu memilih peran.
- Beranda dengan pencarian, kategori, promo, serta daftar warung beserta rating dan status buka/tutup.
- Detail warung dan menu dengan stok langsung dari database.
- Keranjang, voucher, pilihan titik antar di peta, dan konfirmasi pesanan dengan pembayaran di tempat (COD).
- Ongkos kirim dihitung dari jarak warung ke titik antar.
- Status pesanan yang diperbarui otomatis, pembatalan selama pesanan belum diterima penjual, dan konfirmasi pesanan tiba.
- Riwayat pesanan (tab Aktivitas), tombol Pesan Lagi, dan ulasan.
 
**Penjual**
- Dashboard pesanan dengan tab Masuk, Diproses, Diantar, Selesai, dan Batal.
- Menerima atau menolak pesanan, serta membuka atau menutup warung.
- Menambah, mengubah, dan menghapus menu, termasuk mengatur stok, foto menu, dan status tampil.
- Mengubah data dan foto warung serta menentukan titik lokasi warung di peta.
 
**Kurir**
- Status Online/Offline dan daftar tawaran pesanan beserta jarak dan estimasi waktu.
- Menerima atau menolak tawaran, mengambil makanan di warung, dan menyelesaikan serah terima.
- Riwayat pengantaran serta statistik pesanan selesai dan penghasilan.
 
**Semua peran**
- Halaman Akun dengan statistik sesuai peran, Edit Profil, Pengaturan, dan Keluar.
 
## Teknologi
 
| Bagian | Teknologi |
| --- | --- |
| Aplikasi | Flutter, Dart SDK ^3.13.7 |
| Backend | Supabase (Auth, PostgreSQL, Storage, fungsi dan trigger database) |
| State management | provider |
| Peta dan lokasi | flutter_map, latlong2, geolocator, http |
| Lainnya | image_picker, shared_preferences |
| Desain | Figma |
 
Font yang dipakai adalah Plus Jakarta Sans dan sudah disertakan di `assets/` beserta lisensinya (`OFL.txt`).
 
## Struktur Proyek
 
```
lib/
├── main.dart                 # Titik awal: inisialisasi Supabase dan Provider
├── eats_auth.dart            # Pilih peran, daftar, masuk, dan pengalihan per peran
├── core/
│   ├── theme/                # AppColors dan AppTheme
│   ├── utils/                # formatters, order_status (label, warna, kode pesanan)
│   └── widgets/              # Komponen bersama
├── features/
│   ├── buyer/
│   │   ├── home/             # Beranda pembeli
│   │   ├── cart/             # Keranjang
│   │   └── checkout/         # Titik antar, ongkir, konfirmasi pesanan
│   ├── tenant_menu/          # Detail warung dan menu
│   ├── seller/               # Modul penjual
│   └── courier/              # Modul kurir
├── screens/                  # Akun, edit profil, pengaturan, status, aktivitas, ulasan
└── services/                 # Akses tabel Supabase (tenant, menu, order, review)
test/                         # Unit test dan widget test
docs/database/ERD-eaTS.png    # Diagram relasi database
```
 
## Menjalankan Aplikasi
 
### Prasyarat
- Flutter SDK yang mendukung Dart 3.13.7 atau lebih baru.
- Android Studio dengan emulator, atau perangkat Android yang terhubung.
- Akses ke proyek Supabase tim (lihat bagian [Database Supabase](#database-supabase)).
 
### Langkah
 
```bash
git clone https://github.com/Choirunnisa05/eaTS-B6.git
cd eaTS-B6
flutter pub get
flutter run
```
 
Secara bawaan aplikasi terhubung ke proyek Supabase kelompok. Untuk memakai proyek Supabase lain, berikan URL dan publishable key saat menjalankan aplikasi:
 
```bash
flutter run \
  --dart-define=SUPABASE_URL=https://PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_xxx
```
 
Untuk mencoba di Chrome, jalankan di port 3000 agar sesuai dengan Redirect URL login Google:
 
```bash
flutter run -d chrome --web-port 3000
```
 
### Pengujian
 
```bash
flutter analyze
flutter test
```
 
## Database Supabase
 
Aplikasi memakai enam tabel pada skema `public`:
 
| Tabel | Isi |
| --- | --- |
| `profiles` | Profil semua pengguna. `id` sama dengan id akun Supabase Auth, dan `role` bernilai `buyer`, `seller`, atau `courier`. |
| `tenants` | Data warung, status buka (`is_open`), dan titik lokasi (`latitude`, `longitude`). |
| `menus` | Menu setiap warung, harga, stok, status tampil, dan waktu persiapan. |
| `orders` | Pesanan, titik antar, ongkir (`delivery_fee`), total, status, dan kurir (`courier_id`). |
| `order_items` | Rincian menu dalam pesanan. Nama dan harga disimpan saat checkout. |
| `reviews` | Ulasan pembeli untuk satu pesanan. |
 
![ERD eaTS](docs/database/ERD-eaTS.png)
 
> `database/eats_schema.sql` berisi rancangan skema awal dengan nama kolom berbahasa Indonesia. Nama tabel dan kolom yang dipakai aplikasi adalah yang tercantum pada tabel di atas.
 
**Status pesanan.** Kolom `orders.status` hanya menerima nilai berikut:
 
```
pending → preparing → on_delivery → delivered
   ↘ cancelled (ditolak penjual atau dibatalkan pembeli)
```
 
- Pembeli membuat pesanan (`pending`).
- Penjual menerima pesanan (`preparing`) atau menolaknya (`cancelled`).
- Kurir mengisi `courier_id`, mengambil makanan (`on_delivery`), lalu menyerahkan pesanan (`delivered`).
- Nilai `confirmed` juga diterima database untuk pesanan yang sudah diterima.
 
**Fungsi dan trigger database**
 
| Nama | Fungsi |
| --- | --- |
| `create_order_with_items` | RPC checkout. Menyimpan `orders` dan `order_items` sekaligus, dengan `auth.uid()` sebagai pembeli. |
| `eats_kurangi_stok` | Mengurangi stok saat `order_items` ditambahkan, dan menolak checkout jika stok tidak cukup. |
| `eats_kembalikan_stok` | Mengembalikan stok saat status pesanan menjadi `cancelled`. |
| `handle_new_user` | Membuat baris `profiles` untuk setiap akun baru. |
| `eats_confirm_google_role` | Menyimpan peran yang dipilih saat daftar dengan Google. |
 
**Storage.** Foto menu dan warung disimpan di bucket `eats-images`. Setiap penjual hanya bisa mengunggah ke folder yang bernama sesuai id akunnya.
 
**Pembaruan data.** Halaman memuat ulang data secara berkala: Status Pesanan setiap 10 detik, Beranda Kurir setiap 15 detik, dan Pesanan Penjual setiap 20 detik.
 
### Login dengan Google
 
1. Di Supabase, buka **Authentication → Providers**, aktifkan Google, lalu salin callback URL-nya.
2. Di Google Cloud, buat OAuth client bertipe **Web application** dan masukkan callback URL tadi ke **Authorized redirect URIs**. Pada mode Testing, tambahkan akun Google anggota tim sebagai test user.
3. Isi Client ID dan Client Secret di pengaturan provider Google pada Supabase. Client Secret hanya diisi di dashboard Supabase, tidak di kode aplikasi.
4. Di **Authentication → URL Configuration**, tambahkan Redirect URL berikut:
   - `http://localhost:3000/` untuk Chrome.
   - `id.eats.app://login-callback/` untuk Android.
 
## Ongkos Kirim
 
Ongkos kirim dihitung di `features/buyer/checkout/utils/delivery_fee.dart` berdasarkan jarak rute dari warung ke titik antar:
 
- Rp3.000 untuk 1 km pertama.
- Rp1.000 untuk setiap km berikutnya, dibulatkan ke atas.
- Maksimal Rp10.000.
 
## Tim
 
| Nama | NRP | Bagian | Github Username |
| --- | --- | --- | --- |
| Choirunnisa' Irianti | 5026241010 | Keranjang dan checkout | Choirunnisa05 |
| Afisya Nasywa Tsabitah | 5026241035 | Detail warung dan menu | afisyaanasywa |
| A. Kezia J.I. Manurung | 5026241076 | Kurir | auliakeziaa |
| Muhammad Fasha Asshofa | 5026241095 | Autentikasi dan beranda pembeli | fasshofafasha-code |
| Shabrina Qutrinada | 5026241133 | Akun, edit profil, dan pengaturan | ShabrinaQutrinada |
| Daniel Evan Aditya Nugraha | 5026241135 | Penjual | VGAdit |
| Nafisa Putri Az Zahroh | 5026241184 | Status pesanan, aktivitas, dan ulasan | nafisaputri-cmd |
 
Dosen pengampu: Rahmatika Jagad Pramundito, S.Kom., M.Kom.
 
## Alur Kontribusi
 
Setiap anggota bekerja di branch fiturnya sendiri, lalu menggabungkannya ke `main` melalui pull request.
 
```bash
git checkout main
git pull origin main
git checkout -b feature/nama-fitur
# ... ubah kode ...
git add .
git commit -m "feat(modul): deskripsi singkat"
git push -u origin feature/nama-fitur
```
 
Jangan commit kunci rahasia, termasuk Google Client Secret atau service role key Supabase.
 
