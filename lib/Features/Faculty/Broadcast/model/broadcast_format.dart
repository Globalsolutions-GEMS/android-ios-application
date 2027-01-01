/// dd/MM/yyyy, 3:30 PM
String broadcastFormatDateTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final period = d.hour >= 12 ? 'PM' : 'AM';
  return '${two(d.day)}/${two(d.month)}/${d.year}, $hour:${two(d.minute)} $period';
}

String _plural(int n, String unit) => '$n $unit${n == 1 ? '' : 's'}';

/// "Just now", "5 min ago", "3 hr ago", "2 days ago"
String broadcastTimeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} hr ago';
  if (diff.inDays < 30) return '${_plural(diff.inDays, 'day')} ago';
  return broadcastFormatDateTime(d).split(',').first;
}

/// "45 min left", "5 hr left", "3 days left", or "Expired"
String broadcastTimeLeft(DateTime till) {
  final diff = till.difference(DateTime.now());
  if (diff.isNegative || diff.inSeconds == 0) return 'Expired';
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes < 1 ? 1 : diff.inMinutes} min left';
  }
  if (diff.inHours < 24) return '${diff.inHours} hr left';
  return '${_plural(diff.inDays, 'day')} left';
}

/// Less than 24 hours left (and not expired yet).
bool broadcastEndsSoon(DateTime till) {
  final diff = till.difference(DateTime.now());
  return !diff.isNegative && diff.inHours < 24;
}

/// Posted within the last 24 hours.
bool broadcastIsNew(DateTime? createdAt) {
  if (createdAt == null) return false;
  return DateTime.now().difference(createdAt).inHours < 24;
}

String broadcastInitials(String? name) {
  final parts = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

/// "240 KB", "1.5 MB"
String broadcastFileSize(int? bytes) {
  if (bytes == null || bytes <= 0) return '';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}