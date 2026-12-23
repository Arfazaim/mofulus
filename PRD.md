# PRD & Spesifikasi Teknis — MoFulus / BeDuwit Mobile (`mofulus` APK)

Dokumen ini adalah sumber kebenaran tunggal (*single source of truth*) untuk membangun aplikasi Android (**APK**) **MoFulus** (berbasis backend **BeDuwit API**).

> [!NOTE]
> **Konfigurasi Proyek Terkonfirmasi:**
> - **Nama Aplikasi (UI & `android:label`):** `MoFulus` (`com.ilota.mofulus`)
> - **Repositori Backend Lokal:** `/home/ilota/Proyek/BeDuit` (kontrak OpenAPI: `/home/ilota/Proyek/BeDuit/openapi/openapi.yaml`)
> - **Port & Base URL Backend Dev:** `HTTP_PORT=8080` → Default emulator `http://10.0.2.2:8080` (atau `http://localhost:8080` via `adb reverse tcp:8080 tcp:8080` di HP fisik; production `https://api.beduwit.id`)

---

## 1. Visi & Tujuan Produk

**MoFulus** (**BeDuwit**) adalah aplikasi pencatat keuangan pribadi (pemasukan, pengeluaran, dan transfer antar-akun: Bank, E-Wallet, Tunai) yang dirancang khusus untuk kebiasaan transaksi di Indonesia.

**Masalah utama yang diselesaikan:** Mencatat pengeluaran manual itu melelahkan sehingga pengguna berhenti setelah beberapa hari. Di Indonesia, mayoritas transaksi menghasilkan **bukti transfer layar (m-banking / e-wallet / QRIS)** atau **struk kertas kasir**.

**Nilai jual utama (*Core Killer Feature*):**
1. **Direct Share dari M-Banking / E-Wallet:** Selesai transfer di BCA mobile, myBCA, Livin' by Mandiri, BRImo, GoPay, OVO, DANA, atau ShopeePay, pengguna cukup menekan tombol **Bagikan (Share) → MoFulus**. Aplikasi langsung terbuka dengan form transaksi yang sudah terisi otomatis (*draft*), pengguna mengecek 2 detik, pilih akun, lalu tekan **Simpan**.
2. **Kamera / Galeri Struk Fisik:** Foto struk minimarket/restoran → teks diekstrak secara instan di HP (*On-Device OCR*) → dikirim bersama gambar ke backend → form konfirmasi langsung terisi.

> [!IMPORTANT]
> Hasil *scan* struk dari backend **bukan** transaksi yang tersimpan dan belum mengubah saldo. Saldo baru berubah ketika pengguna menekan tombol **Simpan / Konfirmasi** yang memanggil `POST /api/v1/transactions`.

---

## 2. Target Platform & Rekomendasi Tech Stack

| Kebutuhan | Pilihan Teknis | Alasan |
|---|---|---|
| Framework | **Flutter** (Dart 3+, Material 3) | Satu codebase, performa native Android tinggi, ekosistem plugin kamera/share/OCR matang |
| Target OS MVP | **Android 8.0+ (API 26+)** — output `.apk` / `.aab` | Mendukung *Android Share Sheet* (`ACTION_SEND`) secara penuh |
| State Management | `flutter_riverpod` | Bersih, *testable*, mudah menangani *async state* & *auth session* |
| Routing | `go_router` | Mendukung *auth guard* dan *deep-link / share intent redirect* |
| HTTP Client | `dio` | Mendukung `MultipartFile`, *request/response interceptor*, dan *queued token refresh* |
| Penyimpanan Token | `flutter_secure_storage` | Menyimpan `access_token` dan `refresh_token` terenkripsi (Android Keystore) |
| Tipe Uang | `decimal` + `intl` | **Dilarang memakai `double`** untuk nominal uang; `intl` dipakai khusus format tampilan `Rp 150.000` |
| On-Device OCR | `google_mlkit_text_recognition` (Latin) | Gratis, berjalan *offline* <200 ms di HP, dikirim ke field `ocr_text` backend |
| Share Listener | `receive_sharing_intent` | Menangkap gambar yang di-*share* dari aplikasi bank/e-wallet (kondisi *cold start* maupun *background*) |
| Kamera & Galeri | `image_picker` + `flutter_image_compress` | Ambil foto & kompres ke JPEG maks sisi panjang 1600px (kualitas 85%, <1.5 MB) sebelum unggah |
| UUID & Idempotensi | `uuid` (`v7` atau `v4`) | Menghasilkan `Idempotency-Key` unik untuk mencegah transaksi ganda saat sinyal lemah |
| Ikon Kategori | `lucide_icons` (atau `lucide_icons_flutter`) | Cocok 1:1 dengan nama ikon bawaan di database backend (`utensils`, `car`, `shopping-bag`, dll.) |

---

## 3. Aturan Non-Negotiable di Sisi Client

1. **Jangan pernah menggunakan `double` atau `num` untuk kalkulasi maupun serialisasi uang.**
   - Semua nominal uang dikirim dan diterima dari API dalam bentuk **String desimal 2 angka di belakang koma** (contoh: `"150000.00"`), bukan angka JSON.
   - Parse dengan paket `Decimal.parse(rawString)`. Untuk IDR, tampilkan ke layar tanpa `,00` jika bulat (`Rp 150.000`), tetapi kirim ke API tetap sebagai string angka valid (mis. `"150000"` atau `"150000.00"`).
2. **Idempotency pada setiap pencatatan uang.**
   - Setiap kali layar form "Tambah Transaksi" atau "Transfer" dibuka, *generate* satu UUID untuk header `Idempotency-Key`.
   - Jika koneksi *timeout* dan pengguna menekan tombol **Simpan** lagi pada form yang sama, kirim **key yang sama**.
   - Backend mengembalikan `201 Created` untuk transaksi baru dan `200 OK` untuk *replay idempotent* — anggap keduanya sukses.
3. **Single-Flight Refresh Token (Wajib untuk mencegah Auto-Logout!).**
   - Backend menggunakan **rotasi refresh token ketat dengan deteksi pencurian (*family reuse detection*)**. Jika token refresh yang sama dipakai 2 kali secara paralel, backend akan mencabut seluruh sesi (*revoke family*) dan pengguna ter-logout paksa.
   - Gunakan `QueuedInterceptorsWrapper` di `Dio` (atau `Completer` mutex) sehingga saat beberapa request mendapat `401 UNAUTHENTICATED` bersamaan, hanya **1 request** `POST /api/v1/auth/refresh` yang jalan, sementara request lain menunggu token baru selesai disimpan.
4. **Zona Waktu.**
   - API selalu menerima dan mengembalikan waktu dalam format **RFC 3339 UTC** (`2026-12-23T15:30:00Z`).
   - Konversi ke zona waktu perangkat pengguna (`.toLocal()`, default `Asia/Jakarta` / WIB) saat ditampilkan di layar, dan `.toUtc().toIso8601String()` saat dikirim ke API.

---

## 4. Alur Pengguna Utama (User Flows)

### 4.1 Alur Unggulan: Direct Share Bukti Transfer & Scan Struk

```mermaid
sequenceDiagram
    participant AppBank as App M-Banking / Galeri / Kamera
    participant App as MoFulus APK (Flutter)
    participant MLKit as Google ML Kit (On-Device)
    participant API as beduwit-api

    AppBank->>App: Share Image (ACTION_SEND) / Ambil Foto
    App->>App: Kompres gambar (JPEG <= 1600px, strip noise)
    App->>MLKit: Ekstrak teks lokal (Latin TextRecognizer)
    MLKit-->>App: rawOcrText (< 200ms)
    App->>API: POST /api/v1/receipts/scan (multipart: image + ocr_text)
    API-->>App: 200 OK { receipt_id, draft (amount, occurred_at, merchant, suggested_category, confidence), warnings }
    App->>App: Buka Form Konfirmasi Pra-Isi (highlight field confidence < 0.75)
    App->>App: Auto-pilih Akun yang cocok dengan draft.provider (bca/mandiri/bri/gopay/ovo)
    Note over App: User cek nominal, pilih akun/kategori jika perlu, klik Simpan
    App->>API: POST /api/v1/transactions (Header: Idempotency-Key, body: receipt_id, source: "share"|"camera", ...)
    API-->>App: 201 Created (Saldo akun otomatis terpotong & struk berstatus confirmed)
```

**Detail UX Layar Konfirmasi Struk:**
- Tampilkan *thumbnail* foto struk yang bisa diperbesar (*pinch-to-zoom*) agar pengguna mudah mencocokkan angka tanpa pindah layar.
- Setiap field di `draft` membawa skor `confidence` (`0.0` – `1.0`):
  - Jika `confidence < 0.75` atau `value == null`, beri *badge* atau *border* warna kuning/oranye ("Perlu dicek") agar perhatian pengguna langsung tertuju ke field tersebut.
- Tampilkan daftar `warnings` dari API (jika ada) dalam kotak info ringkas di atas form.
- **Heuristik Auto-Pilih Akun di Client:** Cocokkan `draft.provider` (`"bca"`, `"mandiri"`, `"bri"`, `"gopay"`, `"ovo"`, `"dana"`, `"shopeepay"`, `"jago"`, `"seabank"`) dengan nama akun milik pengguna (pencarian *substring case-insensitive*, misal akun bernama `"BCA Utama"` otomatis terpilih jika `provider == "bca"`). Jika `provider == "qris"` atau tidak cocok, gunakan akun terakhir yang dipakai pengguna (simpan `last_used_account_id` di *local preferences*).
- Jika pengguna keluar sebelum sesi login selesai saat menerima *Share Intent*, tahan URI gambar sementara di memori, arahkan ke Login, lalu lanjutkan proses *scan* otomatis setelah login berhasil.

---

## 5. Daftar Layar & Fitur MVP (Scope APK v1.0)

### 5.1 Autentikasi & Onboarding
1. **Splash / Session Check:** Cek token di `flutter_secure_storage` → panggil `GET /api/v1/me` (atau *refresh* jika kedaluwarsa).
2. **Login & Register:** Input Email, Password (min. 8 karakter), dan Nama (untuk Register). Tangani error `429 RATE_LIMITED` dengan menampilkan hitung mundur dari header `Retry-After`.
3. **Onboarding Akun Pertama:** Jika pengguna baru belum punya akun (`GET /api/v1/accounts` kosong), pandu membuat minimal 1 akun (mis. BCA / GoPay / Dompet Tunai) beserta saldo awal (`opening_balance`).

### 5.2 Beranda (Dashboard)
1. **Total Saldo & Kartu Akun Horizontal:** Menampilkan daftar akun aktif (`bank`, `ewallet`, `cash`) beserta saldo masing-masing.
2. **Ringkasan Bulan Ini:** Memanggil `GET /api/v1/reports/summary` (tanpa parameter `from`/`to` otomatis mengambil bulan berjalan WIB): menampilkan Total Pemasukan, Total Pengeluaran, dan Selisih Bersih (*Net*).
3. **Transaksi Terakhir:** 5–10 transaksi terbaru + tombol "Lihat Semua".
4. **Tombol Aksi Cepat (FAB):**
   - **Scan / Foto Struk** (Kamera atau Galeri → alur §4.1 dengan `source: "camera"`).
   - **Catat Manual** (Pemasukan / Pengeluaran dengan `source: "manual"` / Tab **Transfer Antar-Akun**).

### 5.3 Riwayat Transaksi (Filter & Pencarian)
- *Infinite scroll* berbasis cursor (`?limit=50&cursor=<next_cursor>`).
- Filter: Akun (`account_id`), Kategori (`category_id`), Tipe (`income`, `expense`, `transfer_in`, `transfer_out`), Rentang Tanggal (`from`, `to`), dan pencarian teks `q` (nama *merchant* / catatan, *debounce* 400 ms).
- Klik item → **Detail / Edit / Hapus Transaksi**:
  - Jika transaksi memiliki `transfer_id != null`, tampilkan indikator transfer antar-akun. Mengubah nominal/tanggal/catatan atau menghapus satu sisi transfer otomatis memperbarui kedua sisi di backend.
  - Untuk mengosongkan kategori pada `PATCH /api/v1/transactions/:id`, kirim `"category_id": null` secara eksplisit.

### 5.4 Manajemen Akun & Kategori
- **Akun:** Tambah akun (`bank`, `ewallet`, `cash`), ubah nama/tipe, sesuaikan saldo cepat (`POST /api/v1/accounts/:id/adjust-balance`), arsipkan akun (`DELETE /api/v1/accounts/:id` mengarsipkan akun, bukan menghapus riwayat), serta *toggle* "Tampilkan akun diarsipkan" (`?include_archived=true`).
- **Kategori:** Menampilkan 14 kategori sistem (`is_system: true`, *read-only*) + kategori buatan pengguna (`is_system: false`, bisa tambah/ubah/hapus dengan pemilih warna Hex `#RRGGBB` dan ikon Lucide).

### 5.5 Laporan & Pengaturan Profil
- **Laporan (`GET /api/v1/reports/summary`):** Pemilih bulan / rentang tanggal kustom, *donut/bar chart* pengeluaran per kategori (`by_category` menggunakan warna `color` dari API), dan rincian arus kas per akun (`by_account`).
- **Profil & Privasi:** Menampilkan dan mengubah nama (`GET/PATCH /api/v1/me`), ganti *password* (`POST /api/v1/me/password` — otomatis mencabut sesi perangkat lain), tombol **Keluar** (`POST /api/v1/auth/logout`), dan tombol **Hapus Akun & Seluruh Data Permanen** (`DELETE /api/v1/me` dengan dialog konfirmasi ketik ulang untuk kepatuhan UU PDP).

---

## 6. Kontrak Integrasi Backend (`beduwit-api`)

### 6.1 Format Envelope Standar

- **Base Path:** `<API_BASE_URL>/api/v1` (kesehatan server: `GET /healthz`, `GET /readyz`)
- **Auth Header:** `Authorization: Bearer <access_token>`
- **Response Header:** Setiap response menyertakan `X-Request-ID` (tampilkan atau catat saat terjadi error `500` untuk mempermudah *debugging*).

**Envelope Sukses:**
```json
{
  "data": { ... },
  "meta": {
    "next_cursor": "eyJvY2N1cnJlZF9hdCI..."
  }
}
```
*(Field `meta` hanya muncul pada endpoint berpaginasi seperti `GET /api/v1/transactions`; `next_cursor: null` berarti halaman terakhir).*

**Envelope Error:**
```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid transaction request",
    "details": [
      { "field": "amount", "issue": "must be greater than 0" }
    ]
  }
}
```

**Daftar Kode Error (`error.code`):**
| HTTP | `code` | Penanganan di APK |
|---|---|---|
| 400 | `VALIDATION_ERROR` | Petakan `details[].field` langsung ke pesan error *input field* di form |
| 401 | `UNAUTHENTICATED` | Jalankan *Single-Flight Token Refresh*; jika refresh gagal, hapus sesi & ke layar Login |
| 403 | `FORBIDDEN` | Tampilkan pesan aksi tidak diizinkan (mis. mencoba mengedit kategori bawaan sistem) |
| 404 | `NOT_FOUND` | Data sudah dihapus/kedaluwarsa; segarkan daftar |
| 409 | `CONFLICT` | Tampilkan pesan konflik (mis. nama akun kembar atau mencatat ke akun yang diarsipkan) |
| 413 | `PAYLOAD_TOO_LARGE` | Kompres ulang foto struk di bawah batas unggah (maks. 10 MB) |
| 422 | `RECEIPT_UNPROCESSABLE` | Gambar terlalu buram/kosong; tawarkan "Foto Ulang" atau "Isi Manual" |
| 429 | `RATE_LIMITED` | Baca header `Retry-After` (detik) dan tahan tombol sementara |
| 500 | `INTERNAL` | Tampilkan pesan ramah + `X-Request-ID` |

---

### 6.2 Ringkasan Endpoint & Payload JSON

#### Autentikasi & Profil
- `POST /api/v1/auth/register` → `201`
  - Req: `{ "email": "budi@mail.com", "password": "min8password", "name": "Budi" }`
  - Resp `data`: `{ "user": { "id": "uuid", "email": "...", "name": "...", "created_at": "..." }, "access_token": "...", "refresh_token": "...", "expires_in": 900 }`
- `POST /api/v1/auth/login` → `200` (Req: `{ "email", "password" }`, Resp `data`: sama seperti register)
- `POST /api/v1/auth/refresh` → `200`
  - Req: `{ "refresh_token": "..." }`
  - Resp `data`: `{ "access_token": "...", "refresh_token": "...", "expires_in": 900 }`
- `POST /api/v1/auth/logout` (Auth ✔) → `200`
  - Req: `{ "refresh_token": "..." }` → Resp `data`: `{ "status": "logged_out" }`
- `GET /api/v1/me` (Auth ✔) → `200` → Resp `data`: `UserResponse`
- `PATCH /api/v1/me` (Auth ✔) → `200` → Req: `{ "name": "Nama Baru" }` → Resp `data`: `UserResponse`
- `POST /api/v1/me/password` (Auth ✔) → `200` → Req: `{ "current_password": "...", "new_password": "..." }` → Resp `data`: `{ "status": "password_updated" }` *(mencabut semua refresh token aktif; arahkan user untuk login ulang atau simpan sesi baru)*
- `DELETE /api/v1/me` (Auth ✔) → `200` → Resp `data`: `{ "status": "deleted" }`

#### Akun Keuangan
- `GET /api/v1/accounts?include_archived=false` (Auth ✔) → `200` → Resp `data`: `AccountResponse[]`
- `POST /api/v1/accounts` (Auth ✔) → `201`
  - Req: `{ "name": "BCA Utama", "type": "bank", "currency": "IDR", "opening_balance": "2500000.00" }` (`type`: `"bank" | "ewallet" | "cash"`)
  - Resp `data`: `{ "id": "uuid", "name": "BCA Utama", "type": "bank", "currency": "IDR", "opening_balance": "2500000.00", "balance": "2500000.00", "is_archived": false, "created_at": "...", "updated_at": "..." }`
- `GET /api/v1/accounts/:id` (Auth ✔) → `200`
- `PATCH /api/v1/accounts/:id` (Auth ✔) → `200` (Req opsional: `{ "name"?, "type"?, "is_archived"? }`)
- `DELETE /api/v1/accounts/:id` (Auth ✔) → `200` (Mengarsipkan akun, mengembalikan `AccountResponse` dengan `is_archived: true`)
- `POST /api/v1/accounts/:id/adjust-balance` (Auth ✔, Header `Idempotency-Key: <uuid>`) → `201` (atau `200` saat replay)
  - Req: `{ "actual_balance": "1250000.00", "category_id"?: "uuid", "occurred_at"?: "RFC3339", "note"?: "Penyesuaian saldo" }`
  - Resp `data`: `TransactionResponse` (otomatis membuat transaksi `income` atau `expense` sebesar selisih saldo)

#### Kategori
- `GET /api/v1/categories?type=expense` (Auth ✔, `type` opsional: `income` | `expense`) → `200`
  - Resp `data`: `[{ "id": "uuid", "name": "Makanan & Minuman", "type": "expense", "icon": "utensils", "color": "#EF4444", "is_system": true, "created_at": "...", "updated_at": "..." }]`
- `POST /api/v1/categories` (Auth ✔) → `201` (Req: `{ "name": "Kopi", "type": "expense", "icon": "coffee", "color": "#78350F" }`)
- `PATCH /api/v1/categories/:id` (Auth ✔) → `200` (Hanya kategori milik user `is_system == false`; Req: `{ "name"?, "icon"?, "color"? }`)
- `DELETE /api/v1/categories/:id` (Auth ✔) → `200` (`{ "status": "deleted" }`)

**Pemetaan 14 Ikon Kategori Sistem (`icon` string):**
`utensils`, `car`, `shopping-bag`, `receipt`, `film`, `heart-pulse`, `graduation-cap`, `ellipsis`, `briefcase`, `gift`, `store`, `trending-up`, `sparkles`, `plus-circle`.

#### Transaksi & Transfer
- `GET /api/v1/transactions` (Auth ✔) → `200`
  - Query opsional: `limit` (1–100, default 50), `cursor`, `account_id`, `category_id`, `type` (`income|expense|transfer_in|transfer_out`), `from` (RFC3339), `to` (RFC3339), `q` (maks 100 karakter).
  - Resp: `{ "data": TransactionResponse[], "meta": { "next_cursor": "..." | null } }`
- `POST /api/v1/transactions` (Auth ✔, Header `Idempotency-Key: <uuid>`) → `201` (atau `200` saat replay)
  - Req:
    ```json
    {
      "account_id": "uuid",
      "category_id": "uuid-atau-null",
      "receipt_id": "uuid-atau-null",
      "type": "expense",
      "amount": "45000.00",
      "occurred_at": "2026-12-23T12:15:00Z",
      "merchant": "Kopi Kenangan",
      "note": "Es Kopi Susu",
      "source": "share"
    }
    ```
    *(`source`: `"manual"` | `"share"` | `"camera"`; `type`: `"income"` | `"expense"`)*
- `GET /api/v1/transactions/:id` (Auth ✔) → `200`
- `PATCH /api/v1/transactions/:id` (Auth ✔) → `200` (Req parsial: `{ "account_id"?, "category_id"?, "type"?, "amount"?, "occurred_at"?, "merchant"?, "note"? }`)
- `DELETE /api/v1/transactions/:id` (Auth ✔) → `200` (`{ "status": "deleted" }`)
- `POST /api/v1/transfers` (Auth ✔, Header `Idempotency-Key: <uuid>`) → `201` (atau `200` saat replay)
  - Req: `{ "from_account_id": "uuid", "to_account_id": "uuid", "amount": "500000.00", "fee"?: "2500.00", "fee_category_id"?: "uuid", "occurred_at": "2026-12-23T12:15:00Z", "note": "Top up GoPay" }`
  - Resp `data`: `{ "transfer_id": "uuid", "out_leg": TransactionResponse, "in_leg": TransactionResponse, "fee_leg"?: TransactionResponse }`

#### Scan Struk (Receipt Scanner)
- `POST /api/v1/receipts/scan` (Auth ✔, `Content-Type: multipart/form-data`) → `200`
  - Form fields:
    - `image`: file biner (`image/jpeg`, `image/png`, atau `image/webp`, maks 10 MB).
    - `ocr_text`: *(opsional tetapi sangat disarankan)* string hasil teks ML Kit di HP.
  - Resp `data`:
    ```json
    {
      "receipt_id": "uuid",
      "status": "processed",
      "draft": {
        "provider": "bca",
        "amount": { "value": "150000.00", "confidence": 0.95 },
        "occurred_at": { "value": "2026-12-23T07:32:10Z", "confidence": 0.90 },
        "merchant": { "value": "WARUNG SATE PAK BUDI", "confidence": 0.92 },
        "suggested_category": { "value": "01900000-0000-7000-8000-000000000001", "confidence": 0.95 },
        "warnings": []
      },
      "warnings": [],
      "created_at": "2026-12-23T07:32:15Z",
      "expires_at": "2026-12-26T07:32:15Z"
    }
    ```
- `GET /api/v1/receipts/:id` (Auth ✔) → `200` (Membaca ulang hasil scan)
- `GET /api/v1/receipts/:id/image` (Auth ✔) → `200` (Mengembalikan bytes gambar struk `image/jpeg` atau `image/png` untuk ditampilkan sebagai *thumbnail/zoom* di layar detail & konfirmasi)

#### Laporan
- `GET /api/v1/reports/summary?from=...&to=...&currency=IDR` (Auth ✔) → `200`
  - Resp `data`: `{ "period": { "from", "to" }, "currency": "IDR", "total_income": "...", "total_expense": "...", "net": "...", "transaction_count": 42, "by_category": [...], "by_account": [...] }`

---

## 7. Konfigurasi Android Native yang Wajib Ada (`AndroidManifest.xml`)

Agar aplikasi muncul di menu **Share** m-banking dan bisa memotret struk:

1. **Intent Filter `ACTION_SEND` pada `MainActivity`:**
   ```xml
   <intent-filter>
       <action android:name="android.intent.action.SEND" />
       <category android:name="android.intent.category.DEFAULT" />
       <data android:mimeType="image/*" />
   </intent-filter>
   ```
   Set `android:launchMode="singleTop"` pada `MainActivity` agar saat MoFulus sudah terbuka di *background*, berbagi gambar tidak membuka dua *instance* aplikasi.
2. **Permissions:** `INTERNET` dan `CAMERA` (gunakan *Android Photo Picker* bawaan sistem via `image_picker` sehingga tidak memerlukan izin `READ_MEDIA_IMAGES` yang invasif di Android 13+).
3. **ProGuard / R8 Release Rules:** Pastikan *shrinker* rilis (`flutter build apk --release`) menyertakan aturan `-keep class com.google.mlkit.** { *; }` agar On-Device OCR tidak gagal di APK *release*.

---

## 8. Arsitektur Folder Proyek Flutter yang Disarankan

```text
mofulus/
├── PRD.md
├── pubspec.yaml
├── openapi/
│   └── openapi.yaml            # Salinan kontrak dari beduwit-api
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── config/             # --dart-define=API_BASE_URL=...
│   │   ├── network/            # Dio client, SingleFlightAuthInterceptor, ErrorMapper
│   │   ├── storage/            # SecureTokenStorage & SharedPreferences (last_used_account_id)
│   │   ├── money/              # Decimal formatter & CurrencyInputFormatter (IDR)
│   │   └── router/             # GoRouter + Auth & ShareIntent redirect
│   └── features/
│       ├── auth/               # Login, Register, User session provider
│       ├── accounts/           # Daftar akun, tambah/edit/arsip akun
│       ├── categories/         # Pemetaan ikon Lucide, daftar & CRUD kategori custom
│       ├── transactions/       # Riwayat (cursor pagination + filter), form manual & transfer
│       ├── scanner/            # ShareIntent listener, kompresi gambar, ML Kit OCR, layar konfirmasi draft
│       └── reports/            # Ringkasan bulanan, breakdown kategori & akun
└── test/                       # Unit test formatter uang, auth interceptor, & widget test form draft
```

---

## 9. Urutan Pengerjaan (Build Milestones)

1. **Milestone 1 — Pondasi & Auth:** Setup Flutter, `Dio` + *Single-Flight Refresh Interceptor*, `flutter_secure_storage`, Login/Register/Logout, serta `CurrencyInputFormatter` berbasis `Decimal` (ketik angka otomatis memformat ribuan `150.000` tanpa *float*).
2. **Milestone 2 — Akun, Kategori & Transaksi Manual:** Onboarding akun pertama, Dashboard saldo, CRUD akun & kategori, form tambah transaksi (`income`/`expense`) & transfer (`Idempotency-Key`), serta daftar transaksi dengan *cursor infinite scroll*.
3. **Milestone 3 — Receipt Scanner & Direct Share (Inti):** Integrasi `image_picker` + kompresi + `google_mlkit_text_recognition` → `POST /api/v1/receipts/scan` → layar konfirmasi *draft* dengan *confidence highlight* & auto-pilih akun → pasang `receive_sharing_intent` (`ACTION_SEND`) dan uji langsung *share* dari m-banking/e-wallet.
4. **Milestone 4 — Laporan & Polish Rilis APK:** Grafik laporan bulanan (`GET /api/v1/reports/summary`), hapus akun (`DELETE /api/v1/me`), pengaturan ikon/nama aplikasi, aturan R8/ProGuard, dan build `flutter build apk --release --split-per-abi`.

---

## 10. Definition of Done (Kriteria Lulus Rilis APK v1.0)

- [ ] Share gambar bukti transfer dari m-banking/galeri saat aplikasi mati (*cold start*) maupun hidup (*warm state*) langsung membuka layar konfirmasi *draft* dengan `source: "share"`.
- [ ] On-device ML Kit mengekstrak `ocr_text` dan mengirimkannya bersama gambar terkompresi (< 1.5 MB) ke `/api/v1/receipts/scan`.
- [ ] Tidak ada satu pun tipe `double` yang dipakai menyimpan/menghitung nominal uang.
- [ ] Uji paralel 5 request saat `access_token` kedaluwarsa hanya memicu **1 kali** `POST /api/v1/auth/refresh` dan pengguna tidak ter-logout.
- [ ] Menekan tombol Simpan berulang kali saat jaringan lambat tidak menciptakan transaksi ganda (`Idempotency-Key` bekerja).
- [ ] Build `flutter build apk --release` berhasil diinstal di HP Android fisik dan lolos alur *end-to-end*: Register → Buat Akun → Share Struk → Konfirmasi → Cek Saldo & Laporan.
