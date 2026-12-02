import 'package:intl/intl.dart';

final _money = NumberFormat.currency(locale: 'es_MX', symbol: r'$', decimalDigits: 0);
String money(num v) => _money.format(v);

String hhmm(DateTime d) => DateFormat('HH:mm', 'es_MX').format(d.toLocal());
String dayShort(DateTime d) => _cap(DateFormat('EEE d', 'es_MX').format(d.toLocal()).replaceAll('.', ''));
String dayLong(DateTime d) => _cap(DateFormat("EEEE d 'de' MMMM", 'es_MX').format(d.toLocal()));
String dateTimeLong(DateTime d) =>
    '${_cap(DateFormat("EEE d MMM", 'es_MX').format(d.toLocal()).replaceAll('.', ''))} · ${hhmm(d)}';
String isoDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

String duration(int minutes) => '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')}';

String relative(DateTime d) {
  final diff = DateTime.now().difference(d.toLocal());
  if (diff.inMinutes < 1) return 'Ahora';
  if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
  if (diff.inDays < 7) return 'Hace ${diff.inDays} d';
  return DateFormat('d MMM', 'es_MX').format(d.toLocal());
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
