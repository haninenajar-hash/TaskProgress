// Conversions et mises en forme (dates en français, tailles de fichiers, nombres).

const _months = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];
const _weekdays = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];

String _two(int n) => n.toString().padLeft(2, '0');

/// 28/11/2026
String formatDate(DateTime? date) => date == null ? '—' : '${_two(date.day)}/${_two(date.month)}/${date.year}';

/// 28 nov.
String formatShortDate(DateTime? date) => date == null ? '—' : '${date.day} ${_months[date.month - 1]}';

/// 28/11/2026 à 14:05
String formatDateTime(DateTime? date) =>
    date == null ? '—' : '${formatDate(date)} à ${_two(date.hour)}:${_two(date.minute)}';

/// samedi 28 novembre
String formatLongToday(DateTime date) {
  const fullMonths = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
  return '${_weekdays[date.weekday - 1]} ${date.day} ${fullMonths[date.month - 1]}';
}

/// Format attendu par l'API : 2026-11-28
String toApiDate(DateTime date) => '${date.year}-${_two(date.month)}-${_two(date.day)}';

/// « il y a 3 h », « hier », « 12 nov. »
String timeAgo(DateTime? date) {
  if (date == null) return '';
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return "à l'instant";
  if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
  if (diff.inDays == 1) return 'hier';
  if (diff.inDays < 7) return 'il y a ${diff.inDays} j';
  return formatShortDate(date);
}

/// Nombre de jours entre aujourd'hui et l'échéance (négatif si dépassée).
int daysUntil(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return DateTime(date.year, date.month, date.day).difference(today).inDays;
}

String dueLabel(DateTime? due, {bool done = false}) {
  if (due == null) return '—';
  if (done) return formatDate(due);
  final days = daysUntil(due);
  if (days < 0) return 'En retard de ${-days} j';
  if (days == 0) return "Aujourd'hui";
  if (days == 1) return 'Demain';
  return 'Dans $days j';
}

String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes o';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} Ko';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} Mo';
}

// Lecture tolérante des valeurs JSON

int asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? double.tryParse(value)?.round() ?? 0;
  if (value is bool) return value ? 1 : 0;
  return 0;
}

int? asIntOrNull(dynamic value) => value == null ? null : asInt(value);

bool asBool(dynamic value) => value == true || asInt(value) == 1;

String asString(dynamic value) => value == null ? '' : value.toString();

DateTime? asDate(dynamic value) => value == null ? null : DateTime.tryParse(value.toString());
