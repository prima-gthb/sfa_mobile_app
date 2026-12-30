import 'package:intl/intl.dart';

String formatDateTime(DateTime? value) {
  if (value == null) return '-';
  return DateFormat('dd/MM/yyyy HH:mm').format(value.toLocal());
}

String formatDate(DateTime? value) {
  if (value == null) return '-';
  return DateFormat('dd/MM/yyyy').format(value.toLocal());
}

String formatTime(DateTime? value) {
  if (value == null) return '-';
  return DateFormat('HH:mm:ss').format(value.toLocal());
}

String formatDurationMinutes(int? minutes) {
  if (minutes == null) return '-';
  if (minutes < 60) return '$minutes menit';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '$hours jam' : '$hours jam $rest menit';
}

String formatDistanceKm(double? km) {
  if (km == null) return '-';
  if (km < 1) return '${(km * 1000).round()} m';
  return '${km.toStringAsFixed(2)} km';
}

String formatMeters(double? meters) {
  if (meters == null) return '-';
  if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(2)} km';
  return '${meters.round()} m';
}


String formatMoney(num? value, {String? currency}) {
  if (value == null) return '-';
  final formatted = NumberFormat('#,##0.##', 'en_US').format(value);
  final prefix = (currency ?? '').trim();
  return prefix.isEmpty ? formatted : '$prefix $formatted';
}


String formatQty(num? value) {
  if (value == null) return '0';
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

String formatPercent(num? value) {
  if (value == null || value == 0) return '0%';
  final text = value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
  return '$text%';
}

String formatRupiahInput(num? value) {
  if (value == null) return '';
  return NumberFormat('#,##0.##', 'id_ID').format(value);
}

double? parseRupiahInput(String text) {
  var cleaned = text.replaceAll(RegExp(r'[^0-9,.-]'), '').trim();
  if (cleaned.isEmpty) return null;
  final negative = cleaned.startsWith('-');
  cleaned = cleaned.replaceAll('-', '');
  if (cleaned.contains(',') && cleaned.contains('.')) {
    cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
  } else if (cleaned.contains(',')) {
    cleaned = cleaned.replaceAll(',', '.');
  } else if (cleaned.contains('.')) {
    final parts = cleaned.split('.');
    final looksLikeThousands = parts.length > 2 ||
        (parts.length == 2 && parts.last.length == 3 && parts.first.isNotEmpty);
    if (looksLikeThousands) {
      cleaned = cleaned.replaceAll('.', '');
    }
  }
  final parsed = double.tryParse(cleaned);
  if (parsed == null) return null;
  return negative ? -parsed : parsed;
}

String formatRupiah(num? value) {
  if (value == null) return '-';
  return 'Rp ${NumberFormat('#,##0.##', 'id_ID').format(value)}';
}
