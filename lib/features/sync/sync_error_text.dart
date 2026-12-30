String friendlySyncErrorMessage({required String status, String? technical}) {
  final raw = (technical ?? '').toLowerCase();
  if (status == 'review') {
    return technical != null && technical.isNotEmpty
        ? technical
        : 'Perlu ditinjau sebelum dikirim ulang.';
  }
  if (status == 'conflict') {
    return 'Data di server berbeda dengan data di perangkat. Pilih data yang ingin dipakai.';
  }
  if (raw.contains('owner_user') ||
      raw.contains('pemilik') ||
      raw.contains('pengguna lain')) {
    return 'Antrean ini bukan milik akun yang sedang login.';
  }
  if (raw.contains('jaringan') ||
      raw.contains('network') ||
      raw.contains('timeout') ||
      raw.contains('socket') ||
      raw.contains('connection') ||
      raw.contains('koneksi')) {
    return 'Koneksi ke server terputus. Data akan dicoba lagi saat online.';
  }
  if (raw.contains('izin') ||
      raw.contains('permission') ||
      raw.contains('tidak memiliki')) {
    return 'Akun Anda tidak memiliki izin untuk data ini.';
  }
  if (raw.contains('tidak dapat dijual') || raw.contains('nonaktif')) {
    return 'Produk pada transaksi sudah nonaktif atau tidak dapat dijual.';
  }
  if (raw.contains('stok')) {
    return 'Stok produk tidak mencukupi di server.';
  }
  if (raw.contains('piutang') ||
      raw.contains('kredit') ||
      raw.contains('limit')) {
    return 'Melebihi batas kredit atau piutang outlet.';
  }
  if (status == 'failed') {
    return 'Gagal disinkronkan setelah beberapa percobaan. Periksa data lalu coba kirim ulang.';
  }
  return 'Belum tersinkron. Data akan dicoba lagi secara otomatis.';
}
