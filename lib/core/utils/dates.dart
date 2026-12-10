import 'package:intl/intl.dart';

/// Short, locale-aware note timestamps for cards and lists.
String formatNoteTimestamp(DateTime utc) {
  final DateTime local = utc.toLocal();
  final DateTime now = DateTime.now();
  final bool sameDay =
      local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;
  if (sameDay) {
    return DateFormat.jm().format(local);
  }
  if (local.year == now.year) {
    return DateFormat.MMMd().format(local);
  }
  return DateFormat.yMMMd().format(local);
}

/// Full date used by About, backups, and detail surfaces.
String formatFullDate(DateTime utc) {
  return DateFormat.yMMMMd().add_jm().format(utc.toLocal());
}
