import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../logic/input_sanitizer.dart';
import '../security/secure_prefs.dart';

/// A message from the admins (Firestore `announcements/{id}`), written in
/// the Admin app. Only published (`active == true`) ones are loaded.
class Announcement {
  final String id;
  final String title;
  final String message;
  final DateTime? createdAt;

  const Announcement({
    required this.id,
    required this.title,
    required this.message,
    this.createdAt,
  });

  factory Announcement.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return Announcement(
      id: id,
      // Never trust stored text blindly: clean and limit it again.
      title: InputSanitizer.clean(data['title']?.toString() ?? '',
          maxLength: 80),
      message: InputSanitizer.clean(data['message']?.toString() ?? '',
          maxLength: 1000),
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }

  int get _millis => createdAt?.millisecondsSinceEpoch ?? 0;
}

/// Loads published announcements and remembers, per player on this device,
/// which ones were already read (list opened) or popped up.
class AnnouncementService {
  AnnouncementService._();

  static final AnnouncementService instance = AnnouncementService._();

  static const int maxShown = 50;

  String _seenKey(String phone) => 'announcements_seen_at_$phone';
  String _popupKey(String phone) => 'announcement_popup_id_$phone';

  /// Published announcements, newest first. Empty when offline with no
  /// cache or on any error.
  Future<List<Announcement>> load() async {
    try {
      // Single-field filter, sorted here: no composite index needed.
      final snapshot = await FirebaseFirestore.instance
          .collection('announcements')
          .where('active', isEqualTo: true)
          .limit(maxShown)
          .get()
          .timeout(const Duration(seconds: 8));

      return sortNewestFirst(snapshot.docs
          .map((d) => Announcement.fromMap(d.id, d.data()))
          .where((a) => a.title.isNotEmpty)
          .toList());
    } catch (e) {
      if (kDebugMode) debugPrint('Announcements could not be loaded: $e');
      return const [];
    }
  }

  @visibleForTesting
  static List<Announcement> sortNewestFirst(List<Announcement> items) =>
      items..sort((a, b) => b._millis.compareTo(a._millis));

  Future<int> _seenAt(String phone) async {
    try {
      final prefs = await SecurePrefs.getInstance();
      return prefs.getInt(_seenKey(phone)) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Announcements newer than the last time the player opened the list.
  Future<List<Announcement>> unread(
    String phone,
    List<Announcement> items,
  ) async {
    final seenAt = await _seenAt(phone);
    return unreadSince(seenAt, items);
  }

  @visibleForTesting
  static List<Announcement> unreadSince(int seenAt, List<Announcement> items) =>
      items.where((a) => a._millis > seenAt).toList();

  /// Called when the player opens the announcements list.
  Future<void> markAllRead(String phone, List<Announcement> items) async {
    if (items.isEmpty) return;
    final newest = items.map((a) => a._millis).reduce((a, b) => a > b ? a : b);
    try {
      final prefs = await SecurePrefs.getInstance();
      if ((prefs.getInt(_seenKey(phone)) ?? 0) < newest) {
        await prefs.setInt(_seenKey(phone), newest);
      }
    } catch (_) {}
  }

  /// The newest unread announcement if it has not popped up before;
  /// it is remembered so each one pops up only once.
  Future<Announcement?> takePopup(
    String phone,
    List<Announcement> items,
  ) async {
    final unreadItems = await unread(phone, items);
    if (unreadItems.isEmpty) return null;
    final newest = unreadItems.first;
    try {
      final prefs = await SecurePrefs.getInstance();
      if (prefs.getString(_popupKey(phone)) == newest.id) return null;
      await prefs.setString(_popupKey(phone), newest.id);
    } catch (_) {
      return null;
    }
    return newest;
  }
}

/// Short local date like "06/12/2026 14:05".
String formatAnnouncementDate(DateTime time) {
  final t = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.day)}/${two(t.month)}/${t.year} '
      '${two(t.hour)}:${two(t.minute)}';
}
