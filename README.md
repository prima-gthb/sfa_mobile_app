# SFA Mobile (Flutter)

Aplikasi mobile Sales Force Automation distributor yang terhubung ke custom app Frappe `sfa_mobile`
(ERPNext + HRMS). Cakupan Tahap 2: login OAuth2 PKCE, absensi (Employee Checkin), outlet (cari, peta,
terdekat, pengajuan NOO, pengajuan geo-tag), check-in/check-out kunjungan (GPS + selfie bertimemark).
Cakupan Tahap 3: cek stok nama/kode/barcode, stok per gudang + konversi satuan, harga sesuai outlet + promo
(server-side), Draft Sales Order dengan peringatan stok/limit piutang, dan sinkron offline-first
(master, transaksi, foto) dengan retry/backoff, anti-duplikat UUID, dan penanganan konflik.

## Prasyarat

- Flutter 3.50+ / Dart 3.14+
- Site Frappe dengan app `sfa_mobile` terpasang dan `ensure_oauth_client()` sudah dijalankan
  (`bench migrate` atau `bench --site <site> execute sfa_mobile.setup.ensure_oauth_client`)
- Server dev diakses dari emulator Android: `http://10.0.2.2:8001` (atau URL LAN/perangkat nyata)

## Menjalankan

```bash
export PATH="/home/prima-mahartanto/development/flutter/bin:$PATH"
cd /home/prima-mahartanto/development/sfa_mobile_app
flutter pub get
dart run build_runner build   # hanya bila mengubah tabel Drift
flutter run
```

Di layar login, isi URL server lalu tekan **Masuk dengan Frappe**. Browser eksternal membuka halaman
otorisasi Frappe; setelah login, browser mengarahkan kembali ke `sfa_mobile://oauth/callback` dan
aplikasi menukar authorization code + PKCE verifier menjadi token.

## Konfigurasi OAuth

- Client ID: `sfa-mobile` (public client, `token_endpoint_auth_method = None`)
- Redirect URI: `sfa_mobile://oauth/callback` (Android intent-filter + iOS URL scheme sudah terpasang)
- Scope: `all`; PKCE S256
- Token disimpan di `flutter_secure_storage`; refresh otomatis saat HTTP 401.

## Struktur

```
lib/
  main.dart, app.dart              # bootstrap, deep link listener, ProviderScope
  core/
    auth/                          # PKCE, OAuth service, AuthController
    config/, models/, network/     # AppConfig, model data, ApiClient + SfaApi
    db/                            # Drift cache outlet & kunjungan
    geo/, media/, map/             # GPS, selfie watermark, MapService (OSM/Google)
    router/                        # GoRouter + guard status auth
    storage/, theme/, utils/, widgets/, device/
  features/
    auth/        # Splash, Login
    home/        # HomeShell (4 tab) + Hari Ini (absensi + rute)
    attendance/  # Panel absen masuk/pulang, riwayat
    outlets/     # Cari outlet, peta, terdekat, detail, NOO, geo-tag
    visits/      # Daftar kunjungan, check-in, detail + check-out
    stock/       # Cek stok, detail stok/promo per gudang, cache offline
    orders/      # Draft Sales Order (cart), daftar & detail order, antrean sinkron
    sync/        # Outbox Drift, retry/backoff, konflik, pull master
    profile/     # Profil, muat ulang, logout
```

## Sinkron offline-first (Tahap 3)

- Tabel Drift baru (schema v2): `CachedCatalogItems`, `CachedStockSnapshots`, `CachedWarehouses`,
  `CachedStockOffers`, `CachedOrders`, `SyncOutboxEntries` (termasuk `photo_bytes`, `attempts`,
  `next_attempt_at`, `conflict_json`).
- `sync.pull` menyimpan master (outlet, item+barcode/UOM, gudang, snapshot stok, Pricing Rule, order
  terbaru). Saat offline, cek stok memakai snapshot terakhir + waktu sinkron dan menandai data
  kedaluwarsa setelah `offline_stock_max_age_hours`.
- Draft Sales Order selalu masuk outbox lokal lebih dulu lalu didorong ke `sync.push`; UUID idempotent
  mencegah duplikasi saat retry. Hasil server: `success/exists` (ditandai synced + cache order),
  `conflict` (data server disimpan, ditandai untuk review), `failed` (retry dengan backoff sampai
  `max_sync_retries`, lalu manual). Tab **Order** menampilkan antrean, konflik, dan tombol sinkron.
- Check-in/check-out yang gagal karena jaringan masuk antrean beserta bytes selfie; saat sinkron, foto
  diunggah lebih dulu ke `/api/method/upload_file` (URL dipertahankan agar tidak unggah ulang), lalu
  operasi `visit_checkin`/`visit_checkout` dikirim ke `sync.push`.
- Sinkron otomatis berjalan saat koneksi kembali online (`connectivity_plus`), saat login/beranda,
  dan saat pull-to-refresh; Sync Log dicatat ke server (status `Success/Partial/Failed`).
- Estimasi total di layar draft memakai harga server terakhir yang tersimpan dan diberi label estimasi;
  total final dan peringatan stok/piutang selalu dihitung server saat sinkron.

## Peta

- `SFA Settings.map_provider`: `OSM` (default) atau `Google`.
- OSM memakai `flutter_map` dengan URL tile dari `SFA Settings.osm_tile_url`; bila belum diatur,
  aplikasi menampilkan placeholder (tidak memakai tile publik OpenStreetMap untuk produksi).
- Google memakai `google_maps_flutter` dan `google_mobile_api_key` dari server. Untuk build Android
  Google Maps, tambahkan juga meta-data `com.google.android.geo.API_KEY` di `AndroidManifest.xml`.
- `Geocoder` dan `MapRouter` baru berupa interface (tahap berikutnya).

## Konfigurasi native & HTTPS

- Android: izin lokasi, kamera, internet; intent-filter scheme `sfa-mobile` host `oauth` path
  `/callback`. Build main/release/profile memakai `usesCleartextTraffic=false` dan
  `network_security_config.xml` (`cleartextTrafficPermitted=false`); hanya build **debug** yang
  memakai override `usesCleartextTraffic=true` serta `src/debug/res/xml/network_security_config.xml`
  (`cleartextTrafficPermitted=true`) untuk server lokal/emulator.
- iOS: `NSLocationWhenInUseUsageDescription`, `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`,
  URL scheme `sfa-mobile`. `Runner/Info.plist` (Release/Profile) tidak memiliki pengecualian ATS
  sehingga wajib HTTPS; hanya target Debug yang memakai `Runner/Info-Debug.plist` dengan
  `NSAllowsArbitraryLoads=true` untuk server lokal.
- Aplikasi: build release wajib HTTPS (`validateServerUrl`/`ApiClient` menolak `http://`, default
  URL server dikosongkan, helper login "Wajib HTTPS"); build debug tetap mengizinkan
  `http://10.0.2.2:8001` untuk emulator.

## Validasi

```bash
export PATH="/home/prima-mahartanto/development/flutter/bin:$PATH"
flutter analyze
flutter test
```

Total test Flutter Tahap 3: 45 test lulus (PKCE, OAuth, ApiClient/envelope, model stok/order/sync,
watermark, repository stok offline, outbox sync/conflict/retry, antrean foto check-in, widget login).

## Tahap 4 (selesai) — penagihan, supervisi, dashboard

Model & API baru:
- `core/models/billing.dart`: `OutstandingInvoice`, `BillingSummary`, `BillingOutstandingResult`,
  `PaymentMode`, `PaymentEntryReference`, `PaymentEntryDraft`, `PaymentMutationResult`,
  `PaymentDraftListResult`.
- `core/models/supervision.dart`: periode, ringkasan & total metrik, tim, call, kunjungan, rute,
  peringatan, lokasi (consent/retensi), dashboard pribadi, `RecentOrder`, `DashboardTrendPoint`.
- `SfaApi`: `billingOutstanding`, `billingPaymentModes`, `createPaymentDraft`, `paymentDraftList`,
  `paymentDraftDetail`, `submitPayment`, `supervisionSummary`, `supervisionTeam`, `supervisionCalls`,
  `supervisionVisits`, `supervisionRoutes`, `supervisionAlerts`, `supervisionLocation`, `dashboardMe`.
- `UserProfile`: getter role `isSalesManager`, `isAccountsUser`, `isCanvasser`, `isSalesUser`, `hasRole`.

Fitur:
- **Penagihan** (`features/billing/`): daftar faktur outstanding + toggle jatuh tempo, ringkasan total
  piutang/jatuh tempo, form Draft Pembayaran (jumlah, mode pembayaran dari server, no/tanggal referensi,
  catatan) dengan idempotensi UUID. Bila jaringan gagal, draft masuk outbox `payment_entry_draft` dan
  disinkronkan lewat `sync.push` (tanpa duplikat saat retry/konflik). Tab Draft Pembayaran menampilkan
  status draft/terkonfirmasi; tombol **Konfirmasi Pembayaran** hanya muncul untuk role `Accounts User`
  (server tetap memverifikasi role).
- **Dashboard Pribadi** (`features/dashboard/`): header sapaan + avatar inisial, pemilih periode
  Hari Ini/Minggu Ini/Bulan Ini, kartu capaian omset (nilai capaian, target, progress bar, rentang
  tanggal, invoice, SO belum tertagih), ringkasan aktivitas (piutang, call, strike rate, absensi),
  kartu sinkron terakhir, grafik batang tren omset yang bisa di-scroll horizontal, serta daftar
  kunjungan & order terbaru dalam kartu dengan badge status semantik. Sales Manager tanpa Sales
  Person melihat agregat tim sesuai scope (metrik total + ringkasan tim dengan progress bar).
- **Supervisi Tim** (`features/supervision/`, hanya role Sales Manager): 5 tab — Ringkasan (metrik per
  anggota + total tim), Tim (status absen, kunjungan hari ini, lokasi/sinkron terakhir, badge mock),
  Rute (rencana vs aktual + kunjungan additional), Peringatan (luar radius, mock, GPS mati, outlet lama),
  Lokasi (hanya dengan persetujuan, jendela absen masuk–pulang, masa simpan).
- Navigasi: route `/dashboard`, `/billing`, `/payment-draft`, `/supervision`; tombol cepat di beranda
  (Dashboard, Penagihan, dan Supervisi hanya untuk Sales Manager). SyncController menginvalidasi provider
  billing/supervisi/dashboard setelah sinkron; label antrean `payment_entry_draft` ditambahkan.

Validasi Tahap 4: `flutter analyze` bersih; **53 test Flutter lulus** (termasuk parsing model billing/
supervisi/dashboard, endpoint & envelope API Tahap 4, repository billing online/offline, outbox
`payment_entry_draft` tanpa duplikat, konflik sinkron, submit pembayaran).

## Tahap 5 (selesai) — canvasser, cetak nota Bluetooth 58 mm

Dependency baru: `esc_pos_utils_plus ^2.0.4` (ESC/POS) dan `print_bluetooth_thermal ^1.2.5` (printer
thermal Bluetooth).

Model & API baru:
- `core/models/canvass.dart`: `CanvassDeposit`, `CanvassStockEntryItem`, `CanvassStockEntry`,
  `CanvassPaymentBrief`, `CanvassInvoiceItem`, `CanvassInvoice`, `CanvassSession`, hasil mutasi
  (`CanvassInvoiceMutationResult`, `CanvassPaymentMutationResult`, `CanvassSessionMutationResult`,
  `CanvassStockMutationResult`), `CanvassWarehouses`, `CanvassVehicleWarehouse`,
  `CanvassVehicleStockItem`, `CanvassStockResult`, `CanvassHistory`.
- `SfaApi`: `canvassVehicleWarehouses`, `canvassSessionOpen`, `canvassCurrent`, `canvassCloseSession`,
  `canvassReconcile`, `canvassSessionList`, `canvassSessionDetail`, `canvassVehicleStock`,
  `canvassCreateInvoice`, `canvassCreateReturn`, `canvassCreatePayment`, `canvassInvoiceDetail`,
  `canvassHistory`, `canvassStockLoad`, `canvassStockReturn`.
- `CanvassRepository` + provider Riverpod: operasi sesi/stok/riwayat online; invoice, retur, dan
  pembayaran canvass mencoba API langsung lalu fallback ke outbox (`canvass_invoice`, `canvass_return`,
  `canvass_payment`) dan mendorong `sync.push` (idempotent per UUID, konflik dipetakan ke hasil).
- SyncController menginvalidasi provider canvass; `SyncRepository` sekarang mengambil `server_name`
  outbox dari `invoice`/`stock_entry`/`session` selain `order`/`payment`; label antrean canvass di layar Order.

Fitur:
- **Canvasser** (`features/canvass/`): buka sesi (gudang kendaraan dari server, kas awal, catatan),
  kartu sesi aktif (total invoiced/collected/returns, kas, selisih, stok kendaraan), jual (Sales Invoice
  yang stoknya berkurang dari gudang kendaraan, harga & promo server), pembayaran (Payment Entry Draft
  per faktur), retur (dari faktur asal, qty dapat diubah), tutup sesi dengan setoran (mode pembayaran
  + referensi), riwayat sesi & nota. Rekonsiliasi akhir sesi dilakukan `Accounts User` lewat server.
- **Stock User** (`canvass_stock_screen.dart`): pilih mode Muat Stok (sesi Open, gudang asal utama) atau
  Retur Stok (sesi Closed, gudang tujuan utama), pilih item dari cek stok per gudang, qty, simpan
  Stock Entry; daftar sesi & gudang mengikuti izin server.
- **Cetak nota 58 mm** (`core/printer/`): `ReceiptData` menyusun nota penjualan/retur 32 kolom dari
  detail invoice (header perusahaan, no nota, outlet, item qty × harga, total, pembayaran, sisa);
  `buildEscPosReceipt` menghasilkan bytes ESC/POS paper `mm58` (menormalkan tanda kutip melengkung,
  tanda pisah, dan elipsis ke ASCII; karakter di luar latin1 seperti emoji dan huruf non-Latin
  diganti `?` hanya pada teks cetak tanpa mengubah `ReceiptData`/data tersimpan);
  `BluetoothPrinterService` memakai
  `PrintBluetoothThermal` (cek izin Bluetooth, status adapter, daftar perangkat paired, connect,
  tulis bytes, disconnect); layar `/receipt/:name` menampilkan pratinjau monospace dan mencetak ke
  printer terpasang, menyimpan MAC printer terakhir di secure storage (`AppConfig.keyPrinterMac`).
- Navigasi: route `/canvass`, `/canvass-invoice`, `/canvass-payment`, `/canvass-return`,
  `/canvass-history`, `/canvass-stock`, `/receipt/:name`; tombol cepat beranda **Canvass** (role
  `Canvasser`) dan **Muat Stok** (role `Stock User`); route cek stok meneruskan query `warehouse`.
- Konfigurasi native: Android `BLUETOOTH`/`BLUETOOTH_ADMIN` (maxSdk 30), `BLUETOOTH_CONNECT`,
  `BLUETOOTH_SCAN` (`neverForLocation`); iOS `NSBluetoothAlwaysUsageDescription` dan
  `NSBluetoothPeripheralUsageDescription`.

Validasi Tahap 5: `flutter analyze` bersih; **60 test Flutter lulus** (termasuk parsing model canvass,
pratinjau & bytes ESC/POS 58 mm, endpoint/envelope koneksi API, repository canvass online/offline,
outbox `canvass_invoice`/`canvass_return`/`canvass_payment` tanpa duplikat, konflik sinkron, serta
operasi sesi/stok/detail nota).

## Validasi Tahap 6 (staging)

Tidak ada perubahan kode Flutter pada Tahap 6. Setelah update dan `bench migrate` staging
(`sfa-staging.localhost`), `flutter analyze` tetap bersih dan 60 test Flutter lulus.

## Perbaikan 2026-12-30 — envelope respons Frappe & dukungan desktop Linux

- `ApiEnvelope.fromBody` kini membuka wrapper standar Frappe `{"message": ...}` sebelum membaca envelope
  `status/data/message` aplikasi. Sebelumnya respons nyata dari server (yang selalu dibungkus `message`)
  terbaca sebagai map kosong sehingga daftar outlet/kunjungan/order tampil kosong di perangkat.
- Ditambahkan platform Linux (`linux/` runner single-instance + handler `sfa-mobile://`) agar aplikasi
  dapat dijalankan langsung di desktop untuk uji lokal.
- Test baru untuk wrapper `message` Frappe (sukses dan konflik); `flutter analyze` bersih,
  **62 test Flutter lulus**.

## Perbaikan 2026-12-31 — filter produk aktif Cek Stok

Server (`sfa_mobile`):
- `stock.search_items` menerima parameter `active_only` (default 1) dan setiap item
  mengembalikan field `disabled`; `stock.item_detail`/`stock.availability` juga menerima
  `active_only` agar detail item nonaktif tetap bisa dibuka dari hasil filter OFF.
- `sync.pull` mengambil item `is_sales_item = 1` termasuk yang `disabled = 1` dengan field
  `disabled`, sehingga item yang baru dinonaktifkan ikut terkirim ke cache HP, termasuk pada
  pull inkremental (`since`).
- Pembuatan/perubahan Sales Order dan invoice canvass menolak item nonaktif, termasuk operasi
  yang masuk lewat `sync.push`.

Flutter:
- Cek Stok: pencarian nama, kode item, dan barcode case-insensitive (pencocokan sebagian untuk
  nama dan kode), debounce 300 ms, toggle **Hanya produk aktif** default ON. Saat OFF, item
  nonaktif tampil dengan badge **Nonaktif** dan tidak dapat dipilih untuk Sales Order maupun
  invoice canvass. Filter berlaku sama saat online dan offline.
- Drift schema v3: kolom `disabled` pada `CachedCatalogItems`; migrasi `addColumn` tidak
  menghapus outbox dan menandai `catalog_full_refresh_pending`. Pull master berikutnya mengganti
  katalog secara penuh lalu menghapus penanda tersebut.
- Order offline yang berisi item yang kemudian nonaktif ditandai status **review**
  (`Perlu Review`) di antrean sinkron, tidak dikirim otomatis dan tidak dihapus.

Validasi: `flutter analyze` bersih; **68 test Flutter lulus** (termasuk pencarian/toggle
online-offline, migrasi Drift, pull penuh katalog, dan penandaan review); **62 test integrasi
server `sfa_mobile` lulus** (termasuk stok/order/sync dan canvass).

## Tahap 1 (selesai) — keamanan data antrean & cache

- **Kepemilikan data lokal**: setiap baris cache, KV, dan antrean sinkron kini memiliki
  `owner_server` + `owner_user` (Drift schema v4, primary key gabungan per pemilik). Migrasi
  `TableMigration` bersifat aditif dan tidak menghapus antrean; baris lama diklaim otomatis
  oleh pemilik pertama yang login setelah upgrade.
- **Kirim antrean hanya oleh pemilik**: `SyncRepository` membaca/menghitung/mengubah antrean
  dengan filter pemilik aktif dan menambahkan metadata `owner_user` + `owner_server` pada
  setiap operasi `sync.push`. Server `sfa_mobile` mewajibkan kedua metadata dan memvalidasi
  `owner_user` terhadap `frappe.session.user` (`owner_server` menjaga isolasi cache per server di
  perangkat); operasi tanpa metadata atau milik pengguna lain ditolak mendahului pemeriksaan
  dokumen (pemeriksaan scope sales person/owner per dokumen tetap berlaku). Tidak ada
  DocType/custom field baru pada tahap ini.
- **Logout aman**: logout ditolak bila masih ada antrean aktif (`pending`/`failed`/`conflict`/
  `review`) milik pemilik; dialog menawarkan **Sinkron sekarang**. Setelah antrean kosong,
  logout menghapus cache pemilik lalu menghapus sesi. Sesi berakhir otomatis (401/refresh
  gagal) hanya menghapus token: antrean dan cache tetap tersimpan untuk pemiliknya dan tidak
  dapat dilihat/dikirim oleh user lain di perangkat yang sama.
- **Konflik**: tombol **Gunakan Data Server** membuka konfirmasi yang menjelaskan bahwa
  perubahan lokal pada antrean tersebut dibuang dan data server yang dipakai.
- Test baru Flutter: owner isolation/clear/claim, guard logout (unit + widget), konfirmasi
  konflik, migrasi v2/v3 → v4 tanpa kehilangan outbox. Test server: `sync.push` menolak
  metadata pemilik kosong atau milik pengguna lain.

Validasi Tahap 1: `flutter analyze` bersih; **75 test Flutter lulus**; **34 test server lulus**
pada modul terdampak — `test_canvass` (7), `test_stock_order_sync` (16, termasuk
`test_push_rejects_missing_or_foreign_owner`), dan `test_billing_supervision` (11).

## Tahap 2 (selesai) — fondasi UI, outlet, order, beranda, layar lain

Dependency baru: `mobile_scanner ^7.5.1` (satu-satunya dependency scanner; scanner keyboard tetap
didukung). Tidak ada dependency UI baru dan tidak ada perubahan API/Server pada tahap ini.

### Audit sebelum perubahan (360 dp, skala 1.0 dan 1.5)
- Outlet: `Row` berisi dua `Expanded` (tombol Terdekat + `SegmentedButton` Daftar/Peta) berpotensi
  overflow pada 320 dp/1.5; Terdekat otomatis memindah ke Peta; daftar memakai `ListTile` biasa;
  tidak ada keadaan kosong izin lokasi/koordinat/tile.
- Form Order: dropdown Satuan dan Qty berbagi satu `Row` dengan `suffixIcon/prefixIcon`; estimasi
  total berada di dalam `ListView` (tidak menempel) dan belum menampilkan jumlah item.
- Beranda: menu masih `Wrap` tombol, mengandung item yang sama dengan navigasi bawah, urutan rute
  belum setelah absensi.
- Dashboard/Penagihan: `_MetricGrid` selalu 2 kolom (`(width-8)/2`); ringkasan Penagihan dua kartu
  sejajar; item faktur memakai `ListTile.trailing` untuk nominal + status.
- Cek-in: satu form panjang; placeholder selfie tinggi tetap 140 dp overflow pada skala 1.5.
- Panel absensi di Beranda: `Row` loading tanpa `Expanded` overflow pada 320 dp/1.5.
- Retur/muat stok canvass: qty berada di sisi nama barang dalam satu `Row`.
- Antrean sinkron: pesan `lastError` mentah ditampilkan langsung.

### Komponen & tema bersama
- `core/widgets/form_controls.dart`: `QtyStepper` (bisa diketik, tombol −/+ min 48 dp), `RupiahField`
  (format ribuan id-ID, awalan `Rp`, `parseRupiahInput` mengirim angka murni), dan `BottomActionBar`.
- `core/widgets/common.dart`: `MetricGrid` responsif (1 kolom bila lebar < 360 dp atau skala teks
  >= 1.5, selain itu 2 kolom; nominal memakai `FittedBox` agar tidak terpotong), `EmptyState`, dan
  `showConfirmationDialog`.
- `core/theme/app_theme.dart`: Material 3, target sentuh minimum 48 dp pada tombol dan padding input.

### Perubahan layar
- **Outlet** (`outlets_screen.dart`): pencarian penuh, `TabBar` Daftar | Peta selebar layar, baris
  jumlah outlet + `FilterChip` Terdekat (tap ulang mematikan; tidak pindah tab otomatis), kartu
  outlet (ikon, nama maks 2 baris, kode, territory/kota, jarak), peta sisa layar dengan tombol
  `Lokasi saya` dan bottom sheet marker (nama, jarak, Detail, Check-in), keadaan kosong (tidak ada
  outlet/koordinat, izin lokasi ditolak, URL tile belum diatur), dan layout daftar kiri–peta kanan
  pada lebar >= 840 dp.
- **Form Order** (`order_create_screen.dart`): Satuan di baris sendiri, `QtyStepper` di baris
  sendiri, bar bawah menempel berisi jumlah item, estimasi total, dan tombol `Simpan Draft`.
- **Beranda** (`home_shell.dart`): urutan absensi → rute hari ini → grid menu; grid 3 kolom di HP,
  2 kolom bila skala teks >= 1.5, 4–6 kolom di layar lebar (>= 840/1000/1200 dp); menu mengikuti
  role dan duplikasi navigasi bawah (Order, Cari Outlet) dihapus.
- **Cek Stok**: tombol kamera (`stockScanButton`) membuka `BarcodeScannerScreen`; hasil scan mengisi
  kolom pencarian dan menjalankan pencarian; scanner keyboard (Enter/onSubmitted) tetap bekerja.
- **Dashboard & Penagihan**: `MetricGrid` 1 kolom pada layar sempit/skala besar; kartu faktur
  penagihan memakai kartu dengan nominal dan status di baris bawah.
- **Pembayaran, kas awal, setoran**: `RupiahField` bersama dan dialog konfirmasi sebelum simpan
  (Draft Pembayaran, Pembayaran Canvass, buka sesi, tutup sesi/setoran).
- **Check-in**: bertahap 1) Lokasi, 2) Selfie, 3) Check-in dengan tombol selebar layar.
- **Retur & muat stok canvass**: nama barang di atas, `QtyStepper` di bawah.
- **Antrean sinkron**: pesan error ramah (`sync_error_text.dart`) dan detail teknis dalam
  `ExpansionTile` yang bisa dibuka.

### Screenshot sebelum/sesudah (360 × 720, skala 1.0)
| Sebelum | Sesudah |
|---|---|
| ![Outlet sebelum](docs/screenshots/tahap-2/before_outlets_360.png) | ![Outlet sesudah](docs/screenshots/tahap-2/after_outlets_360.png) |
| ![Beranda sebelum](docs/screenshots/tahap-2/before_home_360.png) | ![Beranda sesudah](docs/screenshots/tahap-2/after_home_360.png) |
| ![Order sebelum](docs/screenshots/tahap-2/before_order_360.png) | ![Order sesudah](docs/screenshots/tahap-2/after_order_360.png) |

Validasi Tahap 2: `flutter analyze` bersih; **89 test Flutter lulus**, termasuk `responsive_ui_test.dart`
(320 dp skala 1.5 serta audit 320/360/412/840 dp dan landscape 640×360 pada skala 1.0/1.5),
`sync_queue_error_test.dart` (pesan ramah + detail teknis antrean), dan test Cek Stok untuk tombol
scan kamera serta scanner keyboard (Enter).

## Tahap 3 (selesai) — mode offline

- **Cache Drift schema v5**: tabel `CachedOutletDetails` (detail outlet + alamat/kontak per pemilik)
  dan `CachedTodayRoutes` (rute hari ini per pemilik + tanggal); detail kunjungan memakai cache
  `CachedVisits` yang sudah ada. Migrasi v4 → v5 hanya menambah tabel dan tidak menghapus antrean.
  `OutletRepository.getOutletDetail`, `VisitRepository.todayRoute`, dan `VisitRepository.detail`
  mengisi cache saat online dan memakai cache saat jaringan gagal; cache tetap ter-scope
  `owner_server` + `owner_user`.
- **Kunjungan lokal offline**: check-in offline membuat `Visit` lokal (`name == uuid`, status
  `Checked In`, `geoStatus` `Menunggu Sinkron`), menyimpannya di cache, lalu membuka layar detail
  kunjungan lokal. Tombol **Buat Order** mengirim UUID kunjungan lokal; check-out offline
  langsung masuk antrean dengan referensi UUID kunjungan dan memperbarui cache lokal menjadi
  `Completed` tanpa menunggu server.
- **Sinkron dua fase dengan pemetaan UUID → nama server**: `SyncRepository.pushOutbox` mengirim
  operasi `visit_checkin` lebih dulu, memetakan UUID kunjungan lokal ke nama `Store Visit` server,
  memperbarui payload antrean turunan (`store_visit`, `visit`, `visit_checkout`) dari UUID ke nama
  server, menghapus cache kunjungan lokal, lalu mengirim order/check-out. Operasi yang masih
  merujuk kunjungan lokal yang belum tersinkron ditahan sampai fase berikutnya.
- **Absensi offline**: `AttendanceRepository` mengantrekan `attendance_checkin`/`attendance_checkout`
  saat jaringan gagal (UUID dikirim sebagai `op_uuid` + payload `uuid`), menyimpan waktu perangkat
  pada `device_time`, dan menampilkan status/riwayat dari cache + overlay antrean lokal. Server
  HRMS `Employee Checkin` menyimpan `custom_sfa_uuid` untuk anti-duplikat retry dan memakai waktu
  perangkat (lihat README `sfa_mobile`).
- **Perbaikan UI yang ditemukan saat audit 320 dp skala 1.5 pada detail kunjungan**: header kunjungan
  tidak lagi memakai `ListTile.trailing` untuk `StatusChip` (dipindah ke kartu bertumpuk), dan
  dropdown alasan tidak order memakai `isExpanded: true` + teks ellipsis sehingga tidak overflow.
- Test baru Flutter: migrasi v4 → v5 tanpa kehilangan outbox, cache offline (outlet/rute/kunjungan/
  riwayat absensi), sinkron dua fase + remap kunjungan lokal, penahanan operasi yang masih merujuk
  kunjungan lokal belum tersinkron, antrean + overlay status absensi offline, serta widget test
  320 dp skala 1.5 untuk check-in offline, Buat Order dengan UUID lokal, dan check-out offline.

Validasi Tahap 3: `flutter analyze` bersih; **99 test Flutter lulus** (termasuk widget test 320 dp
skala 1.5); **65 test server `sfa_mobile` lulus** pada seluruh modul test backend; custom field baru
`Employee Checkin.custom_sfa_uuid` diterapkan lewat `bench migrate` (lihat README server).

## Tahap 4 (selesai) — Sales Order: edit draft, workflow, PDF, cetak 58 mm

Dependency baru: `share_plus ^13.3.1` (satu-satunya dependency baru; untuk membagikan PDF
lewat share sheet sistem). Tidak ada dependency UI baru.

- **Edit draft** (`order_edit_screen.dart`, `order_create_screen.dart`): tombol **Ubah Draft**
  di detail order hanya muncul bila server menandai `editable` (docstatus 0 dan status workflow
  `Draf`/`Ditolak`, belum diajukan). Form edit memuat item draft, tanggal kirim, dan catatan;
  menyimpan lewat `order.update_draft` (mendukung antrean offline yang sudah ada). Server menolak
  perubahan saat order `Menunggu Persetujuan`/`Disetujui`/tersubmit.
- **Tanggal kirim & catatan**: tanggal kirim memakai field standar Sales Order `delivery_date`
  (date picker, dikirim sebagai `YYYY-MM-DD`); catatan disimpan sebagai **Comment** standar
  Frappe lewat `comment` pada `order.create_draft`/`order.update_draft` (bukan custom field) dan
  ditampilkan di bagian **Catatan** pada detail order.
- **Frappe Workflow**: konfigurasi Workflow `SFA Sales Order Approval` disiapkan server
  (`setup.ensure_sales_order_workflow`, dijalankan pada migrate): state `Draf` →
  `Menunggu Persetujuan` → `Disetujui` (docstatus 1) / `Ditolak`; transisi `Ajukan` (Sales
  User/Canvasser), `Setujui`/`Tolak` (Sales Manager), `Perbaiki` (Sales User/Canvasser). Detail
  order mengembalikan daftar aksi workflow untuk user yang login; tombol aksi tampil sesuai
  peran dengan dialog konfirmasi (`order.workflow_action`). `order.submit` kini menyetujui lewat
  workflow (`Setujui`) dan menolak bila order belum diajukan. Custom field
  `Sales Order.workflow_state` dibuat otomatis oleh mekanisme standar Frappe Workflow.
- **PDF standar & berbagi**: tombol **Bagikan PDF** memanggil `order.print_pdf` (server
  merender Print Format standar Sales Order lewat API print Frappe `frappe.get_print`), mengunduh
  PDF terautentikasi, lalu membuka share sheet sistem (`share_plus`).
- **Cetak 58 mm**: `ReceiptData.fromSalesOrder` menghasilkan judul **BUKTI PESANAN** dengan baris
  **BUKAN FAKTUR**; order offline/estimasi diberi label **ESTIMASI** dan catatan total dihitung
  saat sinkron. Layar `order_receipt_screen.dart` memakai panel printer Bluetooth bersama
  (`receipt_print_panel.dart`). Cetak 58 mm tersedia dari detail order, dari dialog simpan
  offline, dan dari kartu antrean order offline.
- **Nomor SO pada check-out otomatis**: detail kunjungan mengisi kolom nomor Sales Order dari
  `sales_order` kunjungan dan menyegarkannya setelah membuat order; server `visit.checkout`
  menautkan Sales Order dari kunjungan (`custom_sfa_store_visit`) bila parameter `sales_order`
  kosong dan memvalidasi kepemilikan/customer order sebelum mengisi `sales_order` + `has_order`.
- Test baru Flutter: `test/stage4_order_test.dart` (model komentar/aksi workflow, receipt 58 mm
  BUKTI PESANAN/BUKAN FAKTUR/ESTIMASI, API workflow & PDF + unduh bytes, widget 320 dp skala 1.5
  detail order dengan aksi workflow/edit/PDF/komentar, widget edit draft dengan tanggal kirim +
  catatan + payload, prefill nomor SO kunjungan).

### Screenshot (360 × 720, skala 1.0)
| Sebelum | Sesudah |
|---|---|
| ![Detail order sebelum](docs/screenshots/tahap-4/before_order_detail_360.png) | ![Detail order sesudah](docs/screenshots/tahap-4/after_order_detail_360.png) |

Layar baru ubah draft: ![Ubah draft order](docs/screenshots/tahap-4/after_order_edit_360.png)

Validasi Tahap 4: `flutter analyze` bersih; **105 test Flutter lulus**; **68 test backend
`sfa_mobile` lulus**; migrasi site dev membuat Workflow `SFA Sales Order Approval` beserta state,
transisi, dan custom field `Sales Order.workflow_state`.

## Tahap 5 (selesai) — data outlet dan produk

Tidak ada screenshot pada tahap ini (sesuai permintaan). Tidak ada dependency, DocType, atau
custom field baru.

- **Riwayat order & faktur per outlet**: detail outlet menampilkan bagian **Riwayat Outlet** berisi
  **Riwayat Order (n)** dari Sales Order dan **Riwayat Faktur (n)** dari Sales Invoice untuk outlet
  tersebut (`outlet.history`), lengkap dengan tanggal, nominal, status/workflow, status faktur
  (Draft/Lunas/Belum lunas/Jatuh tempo/Retur) dan sisa piutang. Order dapat diketuk untuk membuka
  detail order; keadaan kosong dan error dengan tombol coba lagi tersedia. Layout diuji pada 320 dp
  skala 1.5 tanpa overflow. Model baru: `lib/core/models/outlet_history.dart`; provider
  `outletHistoryProvider`.
- **Cek Stok hanya item aktif**: toggle "Hanya produk aktif" dihapus dari layar Cek Stok; pencarian
  nama/kode/barcode selalu memakai item aktif (`disabled = 0`, `is_sales_item = 1`). Cache katalog
  dan cache penawaran stok tidak pernah menyimpan item nonaktif: `cacheCatalogItems`/
  `cacheStockOffers` menghapus item nonaktif yang sudah ada, dan `sync.pull` menyertakan
  `inactive_item_codes` sehingga item yang dinonaktifkan (atau bukan item penjualan) dihapus dari
  cache katalog + penawaran. Order offline yang berisi item yang kemudian nonaktif tetap ditandai
  **review** sebelum item dihapus dari cache.
- **Promo & target**: audit memastikan promo tetap diambil dari **Pricing Rule** lewat mesin harga
  ERPNext (`get_pricing_details`, `sync.pull` `pricing_rules`, tampilan promo Cek Stok) dan target
  dari **Sales Person → targets** (Target Detail + Monthly Distribution) lewat
  `supervision.get_target_amount` (dipakai dashboard & laporan). Test server yang sudah ada
  (`test_promo_and_uom_conversion`, `test_pull_includes_stock_promo_and_orders`,
  `test_supervision_summary_metrics`) tetap lulus; tidak ada perubahan logika.
- **Retur salesman** belum diimplementasikan dan akan dikerjakan hanya jika diminta
  (`Sales Invoice is_return`, draft).
- Test Flutter: `test/stage5_outlet_test.dart` (parsing riwayat + `inactive_item_codes`, endpoint
  `outlet.history`, pull menghapus item nonaktif dari katalog/offer + menandai order review,
  `cacheCatalogItems` menolak item nonaktif, widget detail outlet 320 dp skala 1.5 untuk riwayat
  order/faktur dan keadaan kosong); test Cek Stok/cache diperbarui untuk perilaku hanya aktif.

Validasi Tahap 5: `flutter analyze` bersih; **111 test Flutter lulus**; **69 test backend
`sfa_mobile` lulus**.

## Tahap 6 (siap rilis) — signing release, HTTPS wajib, tab Lokasi

- **Signing release Android resmi**: `android/app/build.gradle.kts` membaca `android/key.properties`
  (di-ignore git; contoh di `android/key.properties.example`) atau environment
  `SFA_KEYSTORE_FILE`, `SFA_KEYSTORE_PASSWORD`, `SFA_KEY_ALIAS`, `SFA_KEY_PASSWORD`.
  Build release memakai `signingConfigs.release`; bila kredensial belum ada, task release gagal
  dengan pesan jelas dan tidak pernah memakai debug keystore. Build debug tetap berjalan tanpa
  keystore. Contoh membuat keystore:
  ```bash
  keytool -genkeypair -v -keystore android/upload-keystore.jks -keyalg RSA \
    -keysize 2048 -validity 10000 -alias upload
  # lalu salin android/key.properties.example -> android/key.properties dan isi nilainya
  flutter build apk --release
  ```
- **Signing iOS**: target Runner memakai automatic signing (`CODE_SIGN_STYLE = Automatic`).
  Tim Apple diisi lewat `ios/Flutter/Local.xcconfig` (di-ignore git; contoh
  `ios/Flutter/Local.xcconfig.example`, berisi `DEVELOPMENT_TEAM` dan bila perlu
  `PROVISIONING_PROFILE_SPECIFIER`), lalu arsipkan lewat Xcode/`flutter build ipa --release`.
- **HTTPS wajib, cleartext hanya di debug**: lihat bagian Konfigurasi native & HTTPS di atas.
  `validateServerUrl` mewajibkan HTTPS pada build release, menolak URL tanpa skema yang salah,
  dan `ApiClient` menolak base URL non-HTTPS di release. Login pada release tidak menampilkan
  bantuan HTTP emulator.
- **Tab Lokasi lewat setting**: `SupervisionScreen` membaca
  `SFA Settings.location_tracking_enabled` dari `auth.app_config`. Bila mati (default server
  sekarang `0`), tab **Lokasi** tidak dirender (4 tab) dan baris lokasi pada Ringkasan/Tim
  disembunyikan; bila admin mengaktifkannya, tab dan baris lokasi tampil kembali.
  Tidak ada tracking latar belakang yang diimplementasikan: `SfaApi.consentStatus`,
  `giveConsent`, dan `pushLocations` tetap tidak dipanggil dari UI/service mana pun.
- Tidak ada dependency baru, DocType baru, atau custom field baru pada tahap ini.
- Test baru: `test/oauth_service_test.dart` (validasi HTTPS/HTTP debug, normalisasi skema) dan
  `test/stage6_release_test.dart` (tab Lokasi tersembunyi saat setting `0`/tidak ada dan tampil
  saat `1` pada 320 dp skala 1.5, termasuk baris lokasi Ringkasan/Tim).

### Screenshot (360 × 720, skala 1.0)
| Sebelum (`location_tracking_enabled=1`) | Sesudah (`location_tracking_enabled=0`) |
|---|---|
| ![Supervisi dengan tab Lokasi](docs/screenshots/tahap-6/before_supervision_lokasi_360.png) | ![Supervisi tanpa tab Lokasi](docs/screenshots/tahap-6/after_supervision_tanpa_lokasi_360.png) |

Validasi Tahap 6: `flutter analyze` bersih; **116 test Flutter lulus**; **69 test backend
`sfa_mobile` lulus**; konfigurasi XML Android dan plist iOS divalidasi (Android SDK tidak
tersedia di lingkungan ini sehingga build APK release dilakukan di mesin ber-SDK dengan
keystore rilis).

## Pengerasan anti-fraud — Tahap 2 (selesai): kesiapan lapangan

Catatan: bagian Tahap 6 di atas bersifat historis. Pada tahap ini layar **Supervisi** dan endpoint
review/approval/rekonsiliasi dipindahkan ke Desk Frappe, tombol **Konfirmasi Pembayaran** dihapus dari
layar Penagihan, dan pelacakan lokasi Flutter diaktifkan hanya antara absen masuk dan pulang dengan
persetujuan pengguna. Default server `location_tracking_enabled` kini `1` untuk instalasi baru.

Perubahan utama:
- **Identitas perangkat & versi aplikasi**: versi aplikasi dinaikkan ke `1.0.0+1`. `ApiClient`
  menerima `headersReader`; semua request membawa `X-SFA-Device-Id` (UUID persisten di secure
  storage `sfa_device_id`), `X-SFA-App-Version` (versi build), dan `X-SFA-Platform`. Pengaturan
  dibangun di `core/device/device_id.dart` (`buildSfaClientHeaders`) dan dipakai provider API serta
  `AuthController`. Kegagalan bootstrap (mis. versi terlalu lama atau perangkat menunggu persetujuan
  admin di Desk) ditampilkan sebagai error login; pengguna tidak dihapus antreannya.
- **Enkripsi database lokal (SQLCipher)**: Drift memakai SQLCipher4 melalui hook pubspec
  `sqlite3: source: sqlcipher4` (dependency langsung `sqlite3`; `sqlite3_flutter_libs` dihapus).
  `openAppDatabase` membuat/menyimpan kunci hex 64 byte di secure storage
  (`AppConfig.keyDbEncryptionKey`). Database plaintext lama (`SQLite format 3`) dimigrasikan dengan
  `ATTACH ... KEY` + `sqlcipher_export`, diverifikasi, lalu file lama dihapus setelah sukses; bila
  gagal file backup `.legacy` dipulihkan. Migrasi ini menjaga seluruh antrean, cache, dan skema Drift
  v5 tetap utuh.
- **Pelacakan lokasi terbatas jam kerja**:
  - `LocationService.watchPosition` memakai `geolocator` stream dengan interval dan distance filter
    dari `SFA Settings`; di Android menampilkan notifikasi foreground ongoing
    ("SFA Mobile melacak lokasi") dengan wake lock.
  - `features/location/`: `LocationRepository` (cache status consent + fallback offline, enqueue titik
    ke outbox `location_point` dengan UUID dan waktu perangkat), `LocationConsentController`/card di
    panel absensi, `LocationTrackingController`/`LocationTrackingHost` yang memulai/menghentikan
    stream berdasarkan login + `location_tracking_enabled` + status absen masuk + consent.
  - Titik lokasi masuk antrean lokal saat offline lalu terkirim lewat `sync.push` (idempotent);
    sinkron otomatis di-debounce tiap 30 detik saat tracking aktif. Pelacakan berhenti saat absen
    pulang, logout, consent tidak ada, atau setting server dimatikan. Mode `mock_location_action=Block`
    mengabaikan titik mock dan menampilkan peringatan.
  - Manifest Android menambah `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, dan
    `POST_NOTIFICATIONS`.
- **Crash/error logger tanpa data sensitif**: `core/diagnostics/crash_logger.dart` menyimpan log
  JSONL maksimal 50 entri di application support (`diagnostics.log`), membersihkan HTML dan menyensor
  token/password/secret/Bearer/email/telepon sebelum disimpan maupun dikirim. `main.dart` memasang
  `FlutterError.onError`, `PlatformDispatcher.onError`, dan `runZonedGuarded`; log dikirim ke
  `diagnostics.log_client_error` saat login/online dan dihapus lokal setelah sukses.
- **Pemisahan operasional mobile vs Desk**:
  - Hapus `lib/features/supervision/` (layar, provider, repository), route `/supervision`, menu
    Supervisi, method supervision di `SfaApi`, dan invalidasi supervision di `SyncController`.
  - Layar Order hanya menampilkan aksi workflow `Ajukan`/`Perbaiki`; tombol **Konfirmasi Pembayaran**
    di layar Penagihan dihapus (draft dikonfirmasi Accounts User di Desk).
  - `test/stage6_release_test.dart` dihapus karena menguji layar Supervisi; test API/model
    disesuaikan dan fake `LocationService` menambahkan `watchPosition`.
- **Signing release & HTTPS**: keystore release PKCS12 dibuat di luar repo
  (`~/keys/sfa_mobile_release.p12`, permission 600) dan `android/key.properties` (gitignored,
  permission 600) menunjuk ke file tersebut; `android/app/build.gradle.kts` sudah memakai
  `signingConfigs.release` dari `key.properties`/environment. Aturan cleartext dari Tahap 6 tetap:
  release/profile `usesCleartextTraffic=false` + `network_security_config` `false`; hanya debug yang
  boleh cleartext lokal. Build APK release tidak dapat dijalankan di lingkungan ini karena Android
  SDK/Java tidak tersedia, jadi verifikasi build release dilakukan di mesin ber-SDK.
- **Dependency/versi**: `pubspec.yaml` versi `1.0.0+1`, `sqlite3` dependency langsung, hook SQLCipher4,
  hapus `sqlite3_flutter_libs` (EOL); `pubspec.lock` ikut diperbarui.

Test Flutter baru (`test/stage2_field_readiness_test.dart`, 7 test):
- Header device/versi terkirim konsisten dan device ID persisten.
- Migrasi database plaintext ke SQLCipher mempertahankan antrean dan KV; file hasil tidak dapat
  dibaca tanpa kunci; reopen dengan kunci berhasil.
- Crash logger menyensor data sensitif, menyimpan/memuat ulang, dan flush ke API lalu menghapus lokal.
- Repository consent cache fallback offline dan enqueue titik lokasi dengan payload benar.
- Kondisi `shouldTrackLocation` hanya aktif saat login, setting aktif, absen masuk, dan consent.
- Controller tracking mengantre titik, update status, dan berhenti saat stop tanpa mengirim lagi.
- Widget kartu consent pada 320 dp skala teks 1.5 dapat memberi persetujuan.

Validasi Tahap 2:
- `flutter analyze` bersih (0 issue).
- **120 test Flutter lulus** (`flutter test`), termasuk test baru dan test lama yang disesuaikan.
- **80 test backend `sfa_mobile` lulus** (79 test sebelumnya + test keamanan REST baru; lihat README
  server untuk rincian dan langkah `bench migrate`/rollback).
- Belum ada build APK/ipa yang dijalankan di lingkungan ini (Android SDK/Java tidak tersedia);
  keystore dan konfigurasi signing sudah disiapkan di luar repo.

## Pengerasan anti-fraud — Tahap 3 (selesai): toko dan kunjungan

Perubahan Flutter (server menegakkan seluruh aturan; aplikasi hanya memberi umpan balik cepat dan
mengirim jejak perangkat yang diminta):
- `core/geo/location_guard.dart` (baru): `locationRejectionReason` memeriksa mock location
  (`mock_location_action=Block`) dan akurasi GPS minimum (`min_gps_accuracy_meters`) sebelum submit.
- `features/outlets/noo_request_screen.dart`: foto outlet selalu wajib diambil (label tombol `Foto *`), menolak lokasi mock/akurasi buruk, mengirim `device_time`,
  `is_mock_location`, `device_id`, dan `app_version`; `DropdownButtonFormField` wilayah memakai
  `isExpanded: true` agar tidak overflow di 320 dp skala teks 1.5.
- `features/outlets/geo_tag_screen.dart`: menolak mock/akurasi buruk dan mengirim `device_time`,
  `is_mock_location`, `device_id`, `app_version`.
- `features/visits/checkin_screen.dart` dan `visit_detail_screen.dart`: validasi bersama untuk
  mock/akurasi sebelum check-in/check-out (payload `checkin_device_time`/`checkout_device_time`,
  `is_mock_location`, `accuracy`, `device_id`, `app_version` tetap dikirim; antrean offline tidak
  berubah).
- `core/models/outlet.dart`: `hasCoordinates` menganggap koordinat `(0, 0)` sebagai tidak ada
  (server menyimpan 0 untuk field Float kosong).
- `core/models/sfa_config.dart`: getter `outletDuplicateRadiusMeters`, `outletNameSimilarityPercent`,
  `deviceTimeSkewMinutes`, `lateSyncMinutes`.
- Foto tetap diunggah sebagai File privat (`ApiClient.uploadFile` default `isPrivate: true`), sesuai
  syarat server foto privat baru milik user dan tidak boleh dipakai ulang.

Test Flutter baru (`test/stage3_field_audit_test.dart`, 5 test):
- `locationRejectionReason` menolak akurasi di atas batas dan mock `Block`, mengizinkan mock `Warn`.
- `SfaConfig` membaca setting field guard baru.
- `NooRequestScreen` mengirim `device_time`, `is_mock_location`, `device_id`, `app_version`, akurasi,
  dan URL foto privat; menampilkan dialog terkirim.
- `NooRequestScreen` pada 320 dp skala 1.5 menolak submit tanpa foto tanpa overflow dropdown.
- `GeoTagScreen` mengirim device trace dan menolak akurasi buruk pada 320 dp skala 1.5.

Validasi Tahap 3: `flutter analyze` bersih; **125 test Flutter lulus**; **87 test backend `sfa_mobile`
lulus** (termasuk 7 test baru `test_field_audit.py`). Detail server, langkah `bench migrate`, dan
rollback ada di README app `sfa_mobile`.

## Pengerasan anti-fraud — Tahap 4 (selesai): order, piutang, retur, stok

Perubahan Flutter (kontrol tetap ditegakkan server; mobile hanya operasional lapangan):
- **Order eskalasi & piutang**: `SalesOrder` memetakan `custom_sfa_credit_flag`,
  `custom_sfa_split_invoice_flag/total/count`, `custom_sfa_requires_escalation`, dan
  `custom_sfa_escalation_reason`; `OrderWarning` memetakan `order_count`/`combined_total` dan
  mengenali `overdue_invoice`/`split_invoice_detected` sebagai peringatan kredit. Layar detail order
  menampilkan banner `Menunggu Persetujuan Eskalasi`, chip `Eskalasi`, alasan eskalasi, dan ringkasan
  pisah nota; dialog simpan draft order mengingatkan persetujuan eskalasi. Aksi approval
  (`Setujui`/`Tolak`) tetap tidak pernah dirender di mobile; hanya `Ajukan`/`Perbaiki`.
- **Retur canvass berstatus draft Workflow**: `CanvassInvoice` memetakan `workflow_state` dan
  `isPendingReturn`; `CanvassSession` memetakan `pending_returns`. Layar retur menampilkan info bahwa
  retur wajib disetujui Sales Manager lalu diterima gudang; setelah `create_return` berhasil aplikasi
  menampilkan pesan "menunggu persetujuan Sales Manager" dan tidak membuka cetak nota final sebelum
  disetujui/diterima. Tombol berubah menjadi **Ajukan Retur Canvass**. Offline/pending tetap masuk
  antrean seperti sebelumnya.
- **Bukti pembayaran bernomor**: `PaymentEntryDraft` memetakan `custom_sfa_receipt_no`;
  `ReceiptData.fromPayment` membuat preview 58 mm berjudul **BUKTI PEMBAYARAN** dengan baris
  `No. Bukti: SFA-RCPT-...`, mode, referensi, status, dan nominal `Dibayar`. Screen baru
  `PaymentReceiptScreen` (route `/payment-receipt/:name`) memakai `ReceiptPrintPanel` yang sudah ada.
  `PaymentDraftScreen` dan `CanvassPaymentScreen` membuka layar cetak bukti setelah server mengembalikan
  nomor bukti; draft pembayaran offline menampilkan pesan bahwa bukti bernomor tersedia setelah
  sinkron. Kartu Draft Pembayaran menampilkan nomor bukti dan tombol **Cetak Bukti**.
- Test baru `test/stage4_antifraud_test.dart` (4 test): pemetaan field eskalasi/warning/pisah nota dan
  `canEdit`; bukti pembayaran 58 mm memuat nomor bukti server (baris ≤ 32 karakter); model retur draft
  pending vs submitted dan `pending_returns`; widget `OrderDetailScreen` 320 dp skala 1.5 menampilkan
  banner eskalasi tanpa tombol approval mobile dan tanpa overflow.

Validasi Tahap 4: `flutter analyze` bersih; **129 test Flutter lulus**; **91 test backend `sfa_mobile`
lulus** (4 test baru `test_stage4_antifraud.py` + penyesuaian test canvass/order). Detail server,
konfigurasi, `bench migrate`, dan rollback ada di README app `sfa_mobile`.

## Pengerasan anti-fraud — Tahap 5 (selesai): pengurangan custom field

Tahap ini mengikuti migrasi server `sfa_mobile` yang memindahkan data ke fitur native
ERPNext/HRMS/Frappe. Tidak ada dependency baru, DocType baru, atau perubahan antrean
offline.

Perubahan Flutter (kompatibel dengan respons native sekaligus fallback key lama selama
masa transisi):

- `core/models/outlet.dart`: `salesPerson` membaca `sales_person` (fallback
  `custom_sfa_sales_person`) dan `toJson()` menulis `sales_person`.
- `core/models/outlet_history.dart`, `sales_order.dart`, dan `canvass.dart`: riwayat
  order/faktur, Sales Order, dan invoice canvass membaca `sales_person`. Properti
  `SalesOrder.customSfaSalesPerson` diganti menjadi `salesPerson`; pemakai di
  `receipt_data.dart` dan detail order ikut disesuaikan.
- `core/models/stock.dart` dan `canvass.dart`: status gudang kendaraan diturunkan dari
  `is_vehicle` / `warehouse_type == 'Vehicle'` (fallback field lama). `toJson()` menulis
  `warehouse_type` dan `is_vehicle`, bukan custom field.
- `core/models/canvass.dart`: `CanvassStockEntry.purpose` membaca `canvass_purpose`,
  fallback `custom_sfa_purpose`, lalu menurunkan dari Stock Entry Type
  `SFA Canvass Load` / `SFA Canvass Return`.
- `core/models/billing.dart`: Payment Entry tetap membaca `custom_sfa_sales_person`
  (server mempertahankan field itu karena Payment Entry tidak punya tabel Sales Team native),
  dengan fallback `sales_person`.

File test berubah/baru:

- `test/stage5_native_fields_test.dart` (baru, 3 test): `WarehouseInfo`/`StockWarehouseRow`
  membaca `warehouse_type`; `CanvassStockEntry` menurunkan purpose dari Stock Entry Type
  dan `canvass_purpose`; `SalesOrder`/`OutletHistory` membaca `sales_person` dan tidak
  lagi menulis key custom lama.
- Penyesuaian fixture test ke key native: `test/models_test.dart`,
  `test/stage5_models_test.dart`, `test/stage4_order_test.dart`,
  `test/offline_photo_sync_test.dart`.

Validasi: `flutter analyze` bersih (0 issue); **132 test Flutter lulus** (`flutter test`).
Detail server (patch migrasi, hook permission Sales Team, `bench migrate`, rollback) ada
di README backend `sfa_mobile` pada bagian “Pengerasan anti-fraud — Tahap 5”.

## Pengerasan anti-fraud — Tahap 6 (selesai): monitoring dan biaya lapangan

Tahap 6 di sisi Flutter menambahkan fitur operasional lapangan **Biaya Lapangan**
(Expense Claim HRMS) dengan antrean offline yang aman, serta tetap menjaga semua
layar supervisi/rekonsiliasi/approval hanya di Desk Frappe.

Perubahan Flutter:

- `core/models/expense.dart`: model `ExpenseType`, `ExpenseOptions`,
  `ExpenseClaimLine`, `ExpenseClaim`, dan `ExpenseClaimMutationResult`.
- `core/network/sfa_api.dart`: endpoint `expense.options`, `expense.create_claim`,
  `expense.list_claims`, dan `expense.detail`.
- `features/expense/expense_repository.dart`: cache opsi biaya dan riwayat terakhir
  di database lokal; `submitClaim` mencoba online lalu saat error jaringan
  memasukkan operasi `expense_claim` ke outbox (UUID idempotent, tidak menggandakan
  antrean saat diulang) dan mencoba push langsung; daftar klaim menggabungkan klaim
  server dengan antrean offline (`Menunggu sinkron`/`Gagal sinkron`).
- `features/expense/expense_providers.dart`: provider repository, opsi, dan daftar
  klaim.
- `features/expense/expense_screen.dart`: form Jenis Biaya, Nominal, Tanggal Biaya
  (date picker, tidak boleh masa depan), Keterangan, Catatan Tambahan; validasi
  nominal > 0; dialog status terkirim/tersimpan offline; daftar riwayat beserta
  status approval (approval tetap dilakukan supervisor di Desk).
- `core/router/app_router.dart`: route `/expense`.
- `features/home/home_shell.dart`: menu grid **Biaya** menuju `/expense`.
- `features/sync/sync_controller.dart`: invalidasi `expenseClaimsProvider` setelah
  sinkronisasi/notify local change.
- `test/stage6_expense_test.dart` (baru, 4 test): parsing model; submit online tanpa
  outbox; submit offline -> outbox -> push ulang tanpa duplikat (op type
  `expense_claim`, payload UUID/amount/jenis); fallback cache opsi dan riwayat saat
  offline.

Validasi Tahap 6: `flutter analyze` bersih (0 issue); **136 test Flutter lulus**
(`flutter test`). Detail server (metrik monitoring, Notification/Assignment Rule,
Insights, Shift HRMS, API Expense Claim, `bench migrate`, rollback) ada di README
backend `sfa_mobile` pada bagian “Pengerasan anti-fraud — Tahap 6”.

## Tahap 1 (baru) — antrean transaksi aman

Perubahan Flutter:

- `features/sync/outbox_policy.dart`: daftar operasi lindung (`payment_entry_draft`,
  `canvass_invoice`, `canvass_return`, `canvass_payment`, `attendance_checkin`,
  `attendance_checkout`, `visit_checkin`, `visit_checkout`), operasi draft order yang boleh
  dibuang (`sales_order`, `sales_order_update`), transaksi uang, dan operasi yang dapat dicetak offline.
- `features/sync/sync_repository.dart`:
  - `discardEntry` menolak operasi lindung (`StateError`) dan mewajibkan alasan untuk draft order;
    sebelum menghapus entri lokal, membuat entri outbox `queue_action` (aksi `discard`, jenis
    transaksi, UUID, nilai lokal, alasan, waktu, device) yang dikirim lewat `sync.push`.
  - `resolveConflictWithServer` mencatat `queue_action` aksi `use_server` beserta salinan
    `local_value` (dan `server_value`/`server_reference` bila ada) sebelum menandai entri synced;
    untuk transaksi uang salinan lokal ini wajib sampai ke server.
  - `markForReview` menandai entri berstatus `review` tanpa menghapus data; antrean tetap dihitung
    aktif sehingga logout tetap ditolak.
- `features/orders/orders_screen.dart`: tombol **Buang** hanya muncul untuk draft order dan
  dialognya mewajibkan alasan; transaksi lindung hanya punya **Kirim Ulang**, **Perlu Review**,
  dan **Gunakan Data Server** saat konflik; dialog Gunakan Data Server meminta alasan opsional dan
  menjelaskan salinan lokal transaksi uang dikirim ke server; tombol cetak offline tersedia untuk
  order, nota/retur canvass, dan bukti pembayaran.
- `core/printer/receipt_data.dart`, `features/orders/order_receipt_screen.dart`,
  `features/sync/offline_receipt_screen.dart`, `core/router/app_router.dart`: nota yang dicetak
  offline mencantumkan baris `UUID: <uuid>` (route `/offline-receipt/:name`) sebagai nomor sementara
  yang dapat dicocokkan dengan `custom_sfa_uuid` server.
- Test: `test/stage1_queue_safety_test.dart` (7 test) mencakup penolakan buang semua transaksi lindung,
  kewajiban alasan draft order + pengiriman log, salinan lokal `Gunakan Data Server` transaksi uang,
  status review tetap aktif, UUID nota offline, UI tanpa tombol Buang untuk transaksi lindung, dan
  dialog Buang draft order wajib alasan; test lama `sync_order_repository_test.dart` dan
  `conflict_confirm_test.dart` disesuaikan.

## Tahap 2 (baru) — tampilan DPP, PPN, total dan label estimasi offline

Perubahan Flutter (server tetap sumber perhitungan pajak; HP tidak mengirim nilai pajak):

- `core/models/canvass.dart`: `CanvassInvoice` memetakan `net_total` dan
  `total_taxes_and_charges` dari respons server.
- `core/printer/receipt_data.dart`: nota 58 mm menampilkan baris `DPP`, `PPN`, dan `Total`.
  Untuk estimasi offline label `DPP (est.)`/`PPN (est.)` dipakai; bila PPN belum dihitung
  server ditampilkan `dihitung server`; nota offline tetap memuat `UUID` dan `ESTIMASI OFFLINE`.
- `features/orders/order_detail_screen.dart`: ringkasan order menampilkan `DPP`, `PPN`, dan
  `Total` dari field server.
- `features/orders/order_create_screen.dart`: bar bawah menampilkan estimasi DPP, `PPN:
  dihitung server`, `Estimasi Total`, dan catatan dihitung ulang server; dialog order tersimpan
  menampilkan DPP/PPN/Total.
- `features/canvass/canvass_invoice_screen.dart`: ringkasan estimasi invoice canvass menampilkan
  DPP estimasi, PPN dihitung server, dan estimasi total.
- Test: `test/stage2_tax_test.dart` (3 test) mencakup pemetaan DPP/PPN invoice canvass, nota
  58 mm order (DPP/PPN/Total, label ESTIMASI/UUID), dan nota offline canvass; penyesuaian test
  `stage4_order_test.dart` (widget detail order menampilkan DPP/PPN/Total) dan
  `responsive_ui_test.dart` (320 dp skala 1.5 menampilkan label estimasi DPP/PPN).

Validasi Tahap 2: `flutter analyze` bersih; **148 test Flutter lulus** (`flutter test`).
Detail server, migrate, dan rollback ada di README backend `sfa_mobile`.

## Tahap 3 (baru) — kontrol tagihan di HP dan status Perlu Review

Perubahan Flutter (server tetap penentu batas pembayaran; HP hanya menampilkan dan mencegah input
jelas melebihi sisa):

- `core/models/billing.dart` dan `core/models/canvass.dart`: `OutstandingInvoice` dan
  `CanvassInvoice` menambahkan `pending_confirmation_amount` dan `available_amount`; getter
  `availableToPay` memakai `available_amount` server atau fallback outstanding bila field belum
  ada.
- `core/models/sync.dart`: `SyncOperationResult` membaca `error_code` dari hasil `sync.push`.
- `features/sync/sync_repository.dart`: kegagalan push `payment_entry_draft` atau
  `canvass_payment` dengan `error_code = payment_exceeds_available` ditandai status `review`
  (Perlu Review) dengan pesan server, tanpa menghapus entri dan tanpa retry otomatis.
- `features/billing/billing_repository.dart` dan `features/canvass/canvass_repository.dart`:
  hasil operasi `review` dipetakan ke outcome review agar layar memberi pesan dan kembali ke
  daftar tanpa menghapus antrean.
- `features/billing/billing_screen.dart`: kartu faktur menampilkan
  `Menunggu konfirmasi <nominal> • Sisa dapat dibayar <nominal>` bila ada pending, dan membawa
  nilai tersebut ke layar draft pembayaran lewat query.
- `features/billing/payment_draft_screen.dart` dan `core/router/app_router.dart`: nominal default
  memakai sisa dapat dibayar, validasi menolak nominal di atas sisa, dan layar menampilkan
  outstanding/pending/sisa; pesan status review ditampilkan.
- `features/canvass/canvass_payment_screen.dart`: default dan validasi memakai
  `invoice.availableToPay`, menampilkan outstanding, menunggu konfirmasi, dan sisa; status review
  ditampilkan tanpa menghapus transaksi.
- Test baru `test/stage3_payment_limits_test.dart` (4 test): pemetaan pending/available dan
  fallback model; kegagalan sync `payment_exceeds_available` untuk payment draft dan canvass
  payment menandai outbox `review` tanpa menghapus payload; repository memetakan hasil push gagal
  ke outcome review dengan outbox tetap 1; widget `PaymentDraftScreen` menampilkan pending dan
  sisa serta memvalidasi input.

Validasi Tahap 3: `flutter analyze` bersih (0 issue); **152 test Flutter lulus** (`flutter test`).
Detail server, custom field, laporan setoran, `bench migrate`, dan rollback ada di README backend
`sfa_mobile`.

Rollback Flutter: revert perubahan Tahap 3. Antrean lokal berstatus `review` tetap tersimpan;
setelah server lama terpasang, entri dapat dikirim ulang manual lewat **Kirim Ulang**. Jangan
membersihkan data aplikasi sebelum antrean dipastikan kosong.

## Tahap 4 (baru) — kredit canvass, jenis pembayaran, dan review supervisor

Perubahan Flutter (server tetap penentu aturan kredit/tunai):

- `features/canvass/canvass_invoice_screen.dart`: pilihan **Jenis Pembayaran** `Kredit`/`Tunai`
  (default Kredit) dikirim sebagai `payment_type` pada payload invoice; catatan bawah menjelaskan
  Tunai wajib lunas dengan Payment Entry tunai submitted sebelum sesi ditutup, sedangkan Kredit
  mengikuti limit piutang, jatuh tempo, dan pisah nota outlet. Status review menampilkan pesan
  server dan kembali tanpa menghapus antrean.
- `core/models/canvass.dart`: `CanvassInvoice` memetakan `custom_sfa_canvass_payment_type`
  menjadi `paymentType`, serta `creditFlag`, `splitInvoiceFlag`, `splitInvoiceTotal`,
  `splitInvoiceCount`, `requiresEscalation`, dan `escalationReason`;
  `CanvassInvoiceMutationResult` memiliki getter `isReview`.
- `features/canvass/canvass_repository.dart`: hasil push offline gagal untuk invoice/retur canvass
  dipetakan ke status `review` dan payload lokal tetap berada di outbox.
- `features/sync/sync_repository.dart`: kegagalan push `canvass_invoice`/`canvass_return`
  ditandai `review` (Perlu Review), `lastError` menyimpan alasan server, `nextAttemptAt` null,
  payload tidak dihapus, dan tidak di-retry otomatis. Kegagalan pembayaran tetap memakai
  `payment_exceeds_available`.
- `features/canvass/canvass_return_screen.dart`: status review retur canvass ditampilkan tanpa
  menghapus antrean.
- `features/orders/orders_screen.dart`: label antrean `queue_action` aksi `review` dikenali.
- Test baru `test/stage4_canvass_credit_test.dart` (3 test): pemetaan tipe pembayaran, jatuh
  tempo, dan flag invoice; kegagalan sync `canvass_invoice` dan `canvass_return` menjadi
  `review` tanpa menghapus payload/ID dan tetap dihitung sebagai antrean aktif (tidak di-retry
  otomatis); repository offline memetakan nota ditolak ke `isReview` dengan outbox tetap 1.

Validasi Tahap 4: `flutter analyze` bersih (0 issue); **155 test Flutter lulus** (`flutter test`).
Detail server (setting pengecualian tunai lunas, verifikasi Payment Entry, custom field, migrate,
rollback) ada di README backend `sfa_mobile`.

Rollback Flutter: revert perubahan Tahap 4. Entri `canvass_invoice`/`canvass_return` yang sudah
berstatus `review` tetap tersimpan di perangkat; setelah server lama terpasang, kirim ulang manual
lewat **Kirim Ulang**. Jangan bersihkan data aplikasi selama antrean masih aktif.

## Tahap 5 (baru) — satu kunjungan aktif dan sinkron kunjungan kronologis

Perubahan Flutter (server tetap penegak aturan; HP menampilkan dan menahan antrean tanpa menghapus):

- `features/sync/sync_repository.dart`: `pushOutbox` tidak lagi mengirim semua check-in lebih dulu.
  Antrean diproses kronologis per kunjungan:
  1. `visit_checkin` dikirim sendiri lebih dulu, lalu UUID lokal dipetakan ke nama server
     (`_buildVisitMapping`) dan referensi `store_visit`/`visit`/checkout pada antrean lain
     di-remap (`_remapVisitReferences`);
  2. order, nota, dan `visit_checkout` milik kunjungan yang sama dikirim berurutan setelah
     check-in berhasil; baru setelah itu kunjungan berikutnya diproses;
  3. bila satu kunjungan gagal/konflik/review atau masih terjadwal ulang, entri berikutnya
     ditahan berstatus `pending` dengan `lastError` berawalan `Ditahan:` yang memuat alasan
     server; antrean tidak dihapus dan otomatis lanjut setelah penghalang berhasil dikirim ulang.
- `core/db/app_database.dart`: `enqueueOutbox` memakai waktu dibuat yang monoton terhadap entri
  terakhir, dan query outbox mengurutkan `createdAt` lalu `rowid` sebagai pemecah seri agar urutan
  kronologis offline terjaga meski resolusi waktu SQLite hanya per detik.
- `features/visits/visit_providers.dart`: `activeVisitProvider` mengambil kunjungan berstatus
  `Checked In` pertama dari daftar kunjungan (termasuk kunjungan lokal offline yang belum punya
  nama server).
- `features/home/home_shell.dart`: kartu **Kunjungan aktif** di beranda menampilkan nama outlet,
  waktu check-in, dan status, beserta tombol **Check-out** menuju detail kunjungan
  (`/visit/:name`).
- `core/models/visit.dart` dan `features/visits/visit_detail_screen.dart`: memetakan dan
  menampilkan informasi penutupan supervisor (`force_closed`, `force_close_reason`,
  `force_closed_by`, `force_closed_at`) sebagai **Ditutup supervisor**.
- `features/orders/orders_screen.dart`: entri outbox yang tertahan menampilkan status **Ditahan**
  beserta pesan alasan dari server.
- Test baru `test/stage5_visit_sync_test.dart` (3 test): urutan kirim dua kunjungan offline
  (`visit_checkin` → `sales_order` + `visit_checkout` → kunjungan berikutnya) beserta pemetaan
  UUID ke nama server; kegagalan satu kunjungan menahan seluruh antrean berikutnya dengan pesan
  `Ditahan:` tanpa menghapus entri, lalu pulih otomatis setelah kirim ulang; widget beranda
  menampilkan kartu kunjungan aktif dan tombol Check-out. Regresi `test/stage3_offline_test.dart`
  (6 test) tetap lulus.

Validasi Tahap 5: `flutter analyze` bersih (0 issue); **158 test Flutter lulus** (`flutter test`).
Detail server (penguncian check-in aktif, API `force_close`, tombol Desk, `bench migrate`, dan
rollback) ada di README backend `sfa_mobile`.

Rollback Flutter: revert perubahan Tahap 5. Entri yang tertahan berstatus `pending` dengan
`lastError` `Ditahan:` tetap aman di perangkat dan akan dicoba ulang saat sinkron berikutnya;
jangan bersihkan data aplikasi selama antrean masih aktif.

## Desain Frappe UI

Penyesuaian tampilan Flutter agar mengikuti gaya Frappe UI:

- Fondasi token baru di `lib/core/theme/app_tokens.dart`: palet netral `#F8F8F8`/putih,
  border hairline `#E2E2E2`, biru aksen `#0C8EF8`, warna semantik sukses/peringatan/oranye/bahaya,
  radius 6/8/10/14, serta `AppStatusTone`.
- `lib/core/theme/app_theme.dart` memetakan token ke Material 3: AppBar putih ber-border bawah,
  card datar ber-border tipis, input putih radius 8 dengan focus ring biru, tombol utama biru,
  tombol sekunder outlined, NavigationBar putih dengan indikator biru lembut, TabBar, chip,
  segmented button, dialog, bottom sheet, snackbar, switch/checkbox/radio, progress, dan tipografi
  yang lebih rapat.
- `lib/core/widgets/common.dart`: `StatusChip` menjadi badge lembut tanpa border tebal dengan
  varian semantik; `InfoBanner` menjadi alert rounded dengan tone/opsional judul; `MetricCard`
  datar dan netral; ditambah `SectionHeader`.
- `lib/core/widgets/form_controls.dart`: `BottomActionBar` tanpa elevation, putih dengan border
  atas hairline; field mengikuti tema input baru.
- Layar utama disesuaikan: HomeShell/beranda (kartu kunjungan aktif biru lembut, tile menu datar,
  bottom navigation bergaya Frappe), Order (panel sinkronisasi ringkas, badge status semantik,
  daftar order dan kartu antrean dengan tone `Ditahan`/`Perlu Review`/`Gagal`), Login (kartu
  terpusat), Profil, Daftar/Detail Kunjungan, Outlet, Billing, Detail Order, Form Order, serta
  warna hardcoded di layar lain diganti token semantik.
- Redesign **Dashboard Pribadi** (`features/dashboard/dashboard_screen.dart`): kartu capaian
  omset gradien biru dengan progress bar, ringkasan aktivitas responsif, grafik batang tren omset,
  daftar kunjungan/order terbaru ringkas, tombol refresh di AppBar, dan pull-to-refresh.

Validasi: `flutter analyze` bersih (0 issue); **158 test Flutter lulus** (`flutter test`), termasuk
audit responsif 320/360/412/840 dp skala 1.0/1.5.

Rollback: revert perubahan desain di Flutter. Tidak ada perubahan skema database, API, atau
perilaku antrean offline.

## Absensi radius dan selfie (Tahap 1)

Perubahan Flutter (validasi tetap ditegakkan server; HP menolak input yang jelas tidak lengkap):

- `features/attendance/attendance_actions.dart`: `performAttendance` sekarang wajib mengambil
  selfie kamera depan lewat `PhotoService`, menambahkan watermark `ABSEN MASUK`/`ABSEN PULANG`
  dengan `addWatermarkToJpeg`/`WatermarkInfo` (lokasi, akurasi, waktu, nama karyawan), lalu
  mengirim bytes foto ke repository. Membatalkan kamera menghasilkan pesan
  `Selfie absensi wajib diambil.` tanpa mengirim absensi.
- `features/attendance/attendance_repository.dart`:
  - check-in/check-out mengunggah selfie privat lewat `SfaApi.uploadPrivateFile` (`is_private=1`)
    sebelum memanggil `attendance.checkin`/`attendance.checkout` dengan field `photo`.
  - bila unggah gagal karena jaringan, entri outbox `attendance_checkin`/`attendance_checkout`
    disimpan dengan `photoBytes` dan `attachmentName` (skema Drift yang sudah ada, tanpa migrasi
    destruktif). Bila unggah sukses tetapi panggilan absensi gagal jaringan, payload antrean
    menyimpan URL foto yang sudah terunggah sehingga tidak mengunggah ulang.
- `features/sync/sync_repository.dart`: upload foto antrean memakai `SfaApi.uploadPrivateFile`
  sehingga foto diunggah lebih dulu sebelum `sync.push` untuk semua tipe operasi berfoto.
- `features/attendance/attendance_widgets.dart` dan `attendance_screen.dart`: menampilkan catatan
  selfie wajib; setelah absensi sukses dengan `outside_radius=1` muncul peringatan
  "absensi di luar radius lokasi kerja"; riwayat menampilkan penanda `Di luar radius`.
- `core/models/attendance.dart`: `AttendanceLog.outsideRadius` diparsing dari
  `custom_sfa_outside_radius`/`outside_radius`.
- `core/models/sfa_config.dart`: getter `attendanceRadiusAction` dan
  `attendanceDefaultShiftLocation`; fallback `minAppVersion` menjadi `1.1.2`.
- Versi aplikasi dinaikkan ke `1.1.2+2` (`pubspec.yaml`) dan `AppConfig.appVersion` ke `1.1.2`.
  Server dengan `min_app_version=1.1.2` akan menolak aplikasi lama dengan pesan yang jelas.

### Test Flutter

- `test/stage3_offline_test.dart`: ditambah kasus positif unggah selfie online (`photo` berisi URL
  file privat), antrean offline menyimpan `photoBytes` + `attachmentName`, lalu terkirim setelah
  upload; regresi antrean/status/cache tetap lulus.
- `test/responsive_ui_test.dart`: widget `AttendanceActionPanel` pada 320 dp skala teks 1.5
  menampilkan catatan selfie dan menolak absen saat `PhotoService` mengembalikan `null` dengan
  pesan `Selfie absensi wajib diambil.` tanpa overflow.
- `test/models_test.dart`: parsing `custom_sfa_outside_radius`.
- `test/stage2_field_readiness_test.dart`: header versi mengikuti `1.1.2`.

Validasi: `flutter analyze` bersih (0 issue); **160 test Flutter lulus** (`flutter test`).

### Langkah uji manual di HP

1. Deploy backend Tahap 1 dan `bench migrate`; buat `Shift Location` dengan koordinat/radius dan
   tugaskan lewat `Shift Assignment`, atau isi `attendance_default_shift_location`. Atur
   `attendance_radius_action` `Block` lalu uji di luar radius (harus ditolak), ubah ke `Warn`
   (harus tersimpan dan tampil peringatan).
2. Login sales di aplikasi versi `1.1.2`, buka Absensi, tekan **Absen Masuk**: kamera depan muncul,
   ambil selfie; batalkan kamera sekali untuk memastikan muncul pesan wajib selfie. Foto yang
   terkirim harus ber-watermark dan tersimpan sebagai File privat pada Employee Checkin.
3. Aktifkan mode pesawat, ulangi absen masuk/pulang; pastikan antrean lokal tetap ada (tidak
   hilang), lalu matikan mode pesawat dan sinkronkan. Pastikan foto diunggah lebih dulu, baru
   absensi terkirim; cek Employee Checkin di Desk memiliki foto dan flag luar radius bila relevan.
4. Centang `Employee.custom_sfa_allow_outside_radius` untuk sales lapangan yang dikecualikan,
   ulangi absen di luar radius mode Block: harus lolos tanpa flag luar radius.
5. Pastikan absen pulang juga meminta selfie dan mengikuti aturan radius yang sama.

### Rollback

- Revert perubahan Flutter Tahap 1. Antrean lama yang belum memiliki foto tetap tersimpan; setelah
  server lama terpasang, entri dapat dikirim ulang. Jangan bersihkan data aplikasi selama antrean
  masih aktif. Bila perlu, turunkan `SFA Settings.min_app_version` di server agar versi lama bisa
  login kembali.

## Bukti transfer non-tunai (Tahap 2)

Perubahan Flutter (validasi uang tetap di server; HP mewajibkan lampiran bagi pembayaran non-tunai):

- `core/models/billing.dart`: `PaymentMode.isCash` (berdasarkan `type == cash`, case-insensitive).
- `features/billing/transfer_proof_field.dart` (baru): widget ambil/ganti/hapus foto bukti transfer
  memakai `PhotoService` (kamera belakang) dan pratinjau `Image.memory`.
- `features/billing/payment_draft_screen.dart` dan
  `features/canvass/canvass_payment_screen.dart`: field bukti transfer muncul hanya saat mode
  pembayaran bertipe selain Cash; submit menolak dengan pesan
  `Foto bukti transfer wajib diambil.` bila belum ada foto. Dropdown mode/faktur dibuat
  `isExpanded` agar tidak overflow di 320 dp skala 1.5.
- `features/billing/billing_repository.dart` dan `features/canvass/canvass_repository.dart`:
  `createDraft`/`createPayment` menerima `photoBytes` dan `attachmentName`; foto diunggah privat
  lebih dulu lalu dikirim sebagai `transfer_proof`. Bila upload atau API gagal jaringan, entri
  outbox menyimpan `photoBytes`, dan bila upload sudah sukses payload antrean menyimpan URL bukti.
- `features/sync/sync_repository.dart`: upload foto antrean untuk `payment_entry_draft` dan
  `canvass_payment` disuntikkan sebagai field `transfer_proof` (operasi lain tetap `photo`),
  termasuk saat memakai `uploadedPhotoUrl` yang sudah tersimpan.

### Test Flutter

Test baru `test/stage2_transfer_proof_test.dart` (6 test lulus):
- `PaymentMode.isCash` untuk Cash, Bank, dan tipe kosong.
- Positif: draft non-tunai online mengunggah bukti privat lalu payload memuat `transfer_proof` dan
  tidak memuat `photo`; offline `photoBytes` masuk outbox dan saat push dikirim sebagai
  `transfer_proof`; `canvass_payment` offline memakai field `transfer_proof`.
- Negatif: `PaymentDraftScreen` non-tunai pada 320 dp skala teks 1.5 menampilkan field bukti dan
  menolak submit tanpa foto (`Foto bukti transfer wajib diambil.`) tanpa overflow; mode Cash tidak
  menampilkan field bukti.

Validasi: `flutter analyze` bersih (0 issue); test terkait
(`stage2_transfer_proof_test`, `billing_repository_test`, `canvass_repository_test`,
`stage3_payment_limits_test`, `offline_photo_sync_test`) lulus 19 test.

### Langkah uji manual di HP

1. Buka Penagihan, pilih faktur, isi jumlah, pilih mode **Cash**: field foto bukti tidak muncul dan
   draft tetap bisa disimpan tanpa foto.
2. Pilih mode non-Cash (mis. Transfer Bank), isi referensi dan tanggal referensi, lalu tekan simpan
   tanpa foto: harus muncul pesan `Foto bukti transfer wajib diambil.`
3. Ambil foto bukti lalu simpan: draft tersimpan, File privat terlampir pada Payment Entry, dan
   Accounts User dapat submit dari Desk. Coba submit draft non-tunai lama tanpa lampiran: harus
   ditolak.
4. Ulangi langkah 3 pada layar **Pembayaran Canvass** dengan mode non-Cash.
5. Mode pesawat: simpan pembayaran non-Cash dengan foto; pastikan antrean tetap ada, lalu sinkronkan.
   Pastikan foto terunggah lebih dulu dan Payment Entry server memiliki lampiran bukti transfer.

### Rollback

- Revert perubahan Flutter Tahap 2. Entri antrean dengan `photoBytes` tetap tersimpan dan dapat
  dikirim ulang setelah server lama terpasang. Jangan membersihkan data aplikasi selama antrean
  aktif.

## Status pengajuan NOO dan geo-tag (Tahap 3)

Perubahan Flutter (server tetap pemfilter pengajuan milik sales; HP menampilkan status dan
menggabungkan antrean offline):

- `core/models/submission.dart` (baru): `SubmissionItem` dan `SubmissionKind` untuk NOO dan geo-tag,
  memetakan status `Pending`/`Approved`/`Rejected`, `review_notes`, `reviewed_by`, `reviewed_at`,
  `creation`, koordinat, alamat, serta serialisasi cache.
- `core/network/sfa_api.dart`: `outletRequestList` dan `geoTagList` memanggil
  `outlet.request_list` dan `outlet.geo_tag_list` dengan query `status`/`limit`.
- `features/outlets/outlet_repository.dart`:
  - `requestList`/`geoTagList` dengan cache KV `outlet_requests_cache`/`geo_tag_requests_cache`
    agar daftar terakhir tetap tampil saat offline.
  - `createRequest`/`createGeoTag` menerima `photoBytes`/`attachmentName`; foto diunggah privat
    lebih dulu, dan bila upload atau API gagal jaringan entri outbox `outlet_request`/`geo_tag`
    disimpan dengan `photoBytes` lalu dikirim lewat `sync.push` (field `photo`). Konstruktor
    menerima `SyncRepository` opsional sebagai argumen keempat sehingga pemanggil lama tetap
    kompatibel.
- `features/outlets/noo_request_screen.dart` dan `geo_tag_screen.dart`: tidak lagi upload foto
  langsung; menyerahkan bytes ke repository, menampilkan dialog `Tersimpan Offline` saat masuk
  antrean, dan memanggil `notifyLocalChange`.
- `features/outlets/submission_status_screen.dart` (baru): layar **Pengajuan Saya** dengan tab
  **NOO** dan **Geo Tag**, kartu status (`Pending`/`Approved`/`Rejected` dan `Menunggu sinkron`),
  catatan review, reviewer/waktu review, serta bagian **Antrean Offline** dari outbox pengguna
  sendiri; menarik untuk refresh dan banner peringatan bila daftar server gagal dimuat.
- `core/router/app_router.dart`: route `/submissions`; `features/home/home_shell.dart`: menu
  **Pengajuan Saya** di beranda.
- `features/sync/sync_controller.dart`: invalidasi provider pengajuan saat ada perubahan lokal.

### Test Flutter

Test baru `test/stage3_submission_status_test.dart` (5 test lulus):
- Positif: `SubmissionItem` memetakan NOO/geo-tag beserta catatan review dan roundtrip cache;
  `SfaApi` memanggil daftar dengan query status/limit; `requestList` memakai cache saat offline;
  NOO dan geo-tag offline masuk antrean dengan `photoBytes`, lalu `sync.push` mengunggah foto
  (`photo`) dan menandai entri `synced`.
- Negatif/UI: layar **Pengajuan Saya** pada 320 dp skala teks 1.5 menampilkan status, catatan
  review, dan item `Menunggu sinkron` dari antrean lokal tanpa overflow, serta memisahkan item
  NOO/geo-tag per tab.
- Regresi `stage3_field_audit_test` (5 test) dan `responsive_ui_test` (13 test) tetap lulus;
  test NOO/geo disesuaikan karena upload foto kini melalui repository.

Validasi: `flutter analyze` bersih (0 issue); **171 test Flutter lulus** (`flutter test`).

### Langkah uji manual di HP

1. Login sales, buat pengajuan NOO dan geo-tag saat online; buka menu **Pengajuan Saya** dan
   pastikan keduanya muncul di tab **NOO**/**Geo Tag** dengan status `Pending`.
2. Di Desk, setujui salah satu dan tolak yang lain dengan catatan review; tarik untuk refresh di
   HP dan pastikan status serta catatan review tampil.
3. Pastikan sales lain tidak melihat pengajuan sales ini (server memfilter berdasarkan Sales
   Person).
4. Aktifkan mode pesawat, buat pengajuan NOO baru (foto wajib) dan geo-tag; pastikan dialog
   `Tersimpan Offline` muncul dan item berstatus `Menunggu sinkron` di **Pengajuan Saya**.
5. Matikan mode pesawat dan sinkronkan; pastikan foto terunggah lebih dulu, item berpindah dari
   **Antrean Offline** ke daftar server dengan status `Pending`, dan tidak ada duplikat.
6. Uji layar pada layar sempit 320 dp dengan ukuran teks 1.5: tab, chip status, dan catatan review
   tidak terpotong/overflow.

### Rollback

- Revert perubahan Flutter Tahap 3. Antrean offline NOO/geo-tag yang belum terkirim tetap tersimpan
  di perangkat (tidak dihapus) dan dapat dikirim ulang setelah server lama terpasang; jangan
  membersihkan data aplikasi selama antrean aktif. Cache daftar pengajuan boleh dibiarkan.

## Perbaikan sinkronisasi dan sesi

- Outbox: hanya entri dengan visit key sama yang ditahan saat kunjungan gagal/konflik/review; transaksi lain tetap terkirim. Check-in kunjungan berikutnya menunggu bila kunjungan sebelumnya masih terbuka di server tanpa menambah `attempts` (ditandai "Ditahan:"). Urutan absensi masuk/pulang dijaga.
- `pullMasters`: mengulang halaman outlet/item (`customer_cursor`/`item_cursor`) sampai habis; cursor disimpan per halaman hanya setelah halaman tertulis ke database dan dibersihkan setelah semua halaman sukses. `inactive_customers` menghapus outlet dari cache hanya setelah semua halaman sukses; antrean yang merujuk outlet tersebut tidak dihapus, tetapi ditandai review.
- Refresh token single-flight: 401 paralel berbagi satu Future; 401 dengan token lama yang sudah diperbarui langsung diulang; logout hanya bila server menolak refresh token (gangguan jaringan tidak logout). Retry upload memakai `FormData.clone()` dan kegagalan retry non-401 tidak memicu logout.
- Push dibatasi maksimal 100 operasi per batch dan titik lokasi tidak menunda transaksi; entri `failed` karena batas 100 operasi dikembalikan ke `pending` satu kali setelah upgrade.
- Sesi offline: profil dan config terakhir disimpan lokal (terikat server dan user); kegagalan jaringan/server saat bootstrap tidak menghapus token; sesi hanya dihapus bila server menolak token/refresh token atau user logout. Profil dan config disegarkan saat koneksi kembali.
- Stok halaman lanjutan: `stock_snapshot` diakumulasi lintas halaman (termasuk saat resume) dan cache stok diganti sekali setelah semua halaman sukses; kegagalan mempertahankan cache lama. `pullMasters` mengirim `include_extras` pada request pertama tiap siklus termasuk resume, dan refresh katalog penuh diulang dari halaman pertama bila belum benar-benar diganti.
- Outlet basi: setiap siklus pull penuh yang sukses menandai outlet dengan id siklus; outlet yang tidak muncul dihapus dari cache hanya setelah semua halaman sukses, lalu antrean yang merujuknya ditandai `review` tanpa dihapus. Skema Drift naik ke versi 6 (`cached_outlets.sync_cycle_id`) dengan migrasi dan test.
- Check-in baru hanya menunggu check-in atau check-out sebelumnya yang belum selesai; order/pembayaran gagal pada kunjungan yang sudah check-out online tidak menahannya, dan penolakan "kunjungan masih Checked In" dari server tetap tanpa menambah `attempts`.
- Tutup sesi canvass mencoba push outbox lebih dulu, memblokir penutupan bila masih ada antrean aktif sesi tersebut sambil menampilkan daftar entri, menghitung ulang default setoran dari detail sesi terbaru, dan tidak menutup bila status antrean/data sesi tidak dapat dipastikan.
- Keputusan server (`Ditolak`/`Sudah Dicatat` dengan nomor dokumen dan alasan) ditarik lewat `sync.pull` `queue_decisions`; entri cocok diarsipkan (`archived`, bukan dihapus) sehingga tidak lagi aktif atau memblokir logout, dan entri dependen ditandai `review` tanpa dihapus. Tanpa keputusan server entri tetap seperti sebelumnya.
- Push yang menerima keputusan final di hasil gagal (`data.queue_decision` dengan status `Ditolak`/`Sudah Dicatat`) langsung mengarsipkan entri tanpa retry dan menandai entri dependen `review`; entri tidak dihapus.
