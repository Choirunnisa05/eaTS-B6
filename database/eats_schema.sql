-- =============================================
-- eaTS Database Schema (final)
-- Supabase / PostgreSQL
-- =============================================

CREATE TABLE users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    peran TEXT NOT NULL CHECK (peran IN ('pembeli', 'penjual', 'kurir')),
    nama_lengkap TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    no_hp TEXT,
    nrp TEXT,
    departemen TEXT,
    foto_url TEXT,
    jenis_kendaraan TEXT,
    nomor_kendaraan TEXT,
    status_verifikasi TEXT DEFAULT 'menunggu_verifikasi'
        CHECK (status_verifikasi IN ('menunggu_verifikasi', 'terverifikasi')),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE tenants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    nama_tenant TEXT NOT NULL,
    lokasi_kantin TEXT NOT NULL,
    kategori_makanan TEXT,
    foto_url TEXT,
    status_buka BOOLEAN DEFAULT FALSE,
    jam_buka TIME,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE menus (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    nama_menu TEXT NOT NULL,
    deskripsi TEXT,
    harga INTEGER NOT NULL CHECK (harga >= 0),
    kategori TEXT,
    foto_url TEXT,
    stok INTEGER NOT NULL DEFAULT 0 CHECK (stok >= 0),
    aktif BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nomor_pesanan TEXT NOT NULL UNIQUE,
    buyer_id UUID NOT NULL REFERENCES users(id),
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    courier_id UUID REFERENCES users(id),
    metode TEXT NOT NULL CHECK (metode IN ('delivery', 'self_pickup')),
    titik_antar TEXT,
    keterangan_titik TEXT,
    catatan_penjual TEXT,
    subtotal INTEGER NOT NULL CHECK (subtotal >= 0),
    ongkir INTEGER DEFAULT 0 CHECK (ongkir >= 0),
    diskon INTEGER DEFAULT 0 CHECK (diskon >= 0),
    total INTEGER NOT NULL CHECK (total >= 0),
    status TEXT NOT NULL DEFAULT 'pesanan_masuk'
        CHECK (status IN (
            'pesanan_masuk',
            'diproses_penjual',
            'dijemput_kurir',
            'tiba_di_titik',
            'selesai',
            'dibatalkan'
        )),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE order_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    menu_id UUID NOT NULL REFERENCES menus(id),
    jumlah INTEGER NOT NULL CHECK (jumlah > 0),
    harga_satuan INTEGER NOT NULL CHECK (harga_satuan >= 0)
);

CREATE TABLE reviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL UNIQUE REFERENCES orders(id) ON DELETE CASCADE,
    rating_makanan INTEGER CHECK (rating_makanan BETWEEN 1 AND 5),
    tag_ulasan TEXT,
    rating_kurir INTEGER CHECK (rating_kurir BETWEEN 1 AND 5),
    komentar TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Izin akses supaya aplikasi Flutter bisa membaca/menulis (tahap pengembangan)
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO anon, authenticated;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated;