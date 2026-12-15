import 'package:intl/intl.dart';

final _idrFormatter = NumberFormat.decimalPattern('id_ID');

String formatIdr(int amount) => 'Rp${_idrFormatter.format(amount)}';

String formatIdrCompact(int amount) {
  if (amount >= 1000) {
    final thousands = amount / 1000;
    final formatted = thousands % 1 == 0
        ? thousands.toInt().toString()
        : thousands.toStringAsFixed(1).replaceAll('.', ',');
    return 'Rp${formatted}rb';
  }
  return 'Rp$amount';
}

String formatDistance(double meters) {
  if (meters < 1000) {
    return '${meters.round()} m';
  }
  final km = meters / 1000.0;
  return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
}

String formatMbps(double mbps) {
  if (mbps % 1 == 0) {
    return '${mbps.toInt()} Mbps';
  }
  return '${mbps.toStringAsFixed(1).replaceAll('.', ',')} Mbps';
}

String formatOperatingHours({
  required String openTime,
  required String closeTime,
  required bool is24Hours,
}) {
  if (is24Hours) return 'Buka 24 Jam';
  return '$openTime–$closeTime WIB';
}

/// Evaluates whether a cafe is currently open, accurately handling overnight
/// closing hours such as 07:00–01:00 or 08:00–00:00.
bool isCafeOpenAt({
  required String openTime,
  required String closeTime,
  required bool is24Hours,
  DateTime? at,
}) {
  if (is24Hours) return true;
  final now = at ?? DateTime.now();
  final openMinutes = _parseTimeToMinutes(openTime);
  final closeMinutes = _parseTimeToMinutes(closeTime);
  if (openMinutes == null || closeMinutes == null) return true;

  final nowMinutes = now.hour * 60 + now.minute;

  // Overnight window (e.g., 07:00 to 01:00 or 08:00 to 00:00)
  if (closeMinutes <= openMinutes) {
    return nowMinutes >= openMinutes || nowMinutes < closeMinutes;
  }

  return nowMinutes >= openMinutes && nowMinutes < closeMinutes;
}

int? _parseTimeToMinutes(String hhmm) {
  final parts = hhmm.split(':');
  if (parts.length < 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return null;
  return h * 60 + m;
}

String formatRelativeTime(DateTime? timestamp, {DateTime? now}) {
  if (timestamp == null) return 'Belum terverifikasi';
  final reference = now ?? DateTime.now();
  final diff = reference.difference(timestamp);
  if (diff.inMinutes < 10) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  return '${(diff.inDays / 7).floor()} mgg lalu';
}
