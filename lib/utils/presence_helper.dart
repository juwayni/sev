import 'package:sevgilim_app/providers/socket_provider.dart';

/// Formats a human-readable presence string ("Aktif" / "X dakika önce
/// aktifti" / ...), preferring a live socket PresenceEvent over the
/// last-known REST-fetched state.
String formatPresence({required PresenceInfo? live, required bool fallbackOnline, required DateTime? fallbackLastSeen}) {
  final bool isOnline = live?.isOnline ?? fallbackOnline;
  if (isOnline) return 'Aktif';

  final DateTime? lastSeen = live?.lastSeen ?? fallbackLastSeen;
  if (lastSeen == null) return 'Çevrimdışı';

  final Duration diff = DateTime.now().difference(lastSeen);

  if (diff.inMinutes < 1) return 'Az önce aktifti';
  if (diff.inMinutes < 60) return '${diff.inMinutes} dakika önce aktifti';
  if (diff.inHours < 24) return '${diff.inHours} saat önce aktifti';
  if (diff.inDays < 7) return '${diff.inDays} gün önce aktifti';
  return 'Uzun süredir çevrimdışı';
}
