import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../logic/input_sanitizer.dart';

/// Company details for the About page, set by admins in the Admin app
/// (Firestore `app_config/about`).
///
/// Limits match the Admin app's `AboutInfo` and `firestore.rules`.
class AboutInfo {
  /// Shown until an admin saves the About page for the first time.
  static const AboutInfo defaults = AboutInfo(
    companyName: 'Noor Softs',
    latitude: 32.0680371,
    longitude: 72.6955344,
  );

  final String companyName;
  final String description;
  final String copyright;
  final String version;
  final String address;
  final String email;
  final String phone;
  final String website;

  /// Map pin; both null when the company has no location set.
  final double? latitude;
  final double? longitude;

  const AboutInfo({
    required this.companyName,
    this.description = '',
    this.copyright = '',
    this.version = '',
    this.address = '',
    this.email = '',
    this.phone = '',
    this.website = '',
    this.latitude,
    this.longitude,
  });

  bool get hasLocation => latitude != null && longitude != null;

  /// Opens the Google Maps app if installed, otherwise maps in the browser.
  Uri? get googleMapsUri => hasLocation
      ? Uri.https('www.google.com', '/maps/search/', {
          'api': '1',
          'query': '$latitude,$longitude',
        })
      : null;

  factory AboutInfo.fromMap(Map<String, dynamic>? data) {
    if (data == null) return defaults;

    // Never trust stored text blindly: clean and limit it again.
    String text(String key, int max) =>
        InputSanitizer.clean(data[key]?.toString() ?? '', maxLength: max);

    final lat = data['latitude'];
    final lng = data['longitude'];
    final hasPin = lat is num &&
        lng is num &&
        lat.isFinite &&
        lng.isFinite &&
        lat.abs() <= 90 &&
        lng.abs() <= 180;
    final website = text('website', 200);
    final name = text('companyName', 80);

    return AboutInfo(
      companyName: name.isEmpty ? defaults.companyName : name,
      description: text('description', 500),
      copyright: text('copyright', 120),
      version: text('version', 30),
      address: text('address', 200),
      email: text('email', 254),
      phone: text('phone', 30),
      website: InputSanitizer.isSafeHttpsUrl(website, maxLength: 200)
          ? website
          : '',
      latitude: hasPin ? lat.toDouble() : null,
      longitude: hasPin ? lng.toDouble() : null,
    );
  }
}

/// Loads the About page details. Works offline from Firestore's cache;
/// falls back to [AboutInfo.defaults] when nothing is available.
class AboutService {
  AboutService._();

  static final AboutService instance = AboutService._();

  Future<AboutInfo> load() async {
    final doc =
        FirebaseFirestore.instance.collection('app_config').doc('about');
    try {
      final snapshot = await doc.get().timeout(const Duration(seconds: 8));
      return AboutInfo.fromMap(snapshot.data());
    } catch (e) {
      if (kDebugMode) debugPrint('About page could not be loaded: $e');
      try {
        final cached = await doc.get(const GetOptions(source: Source.cache));
        return AboutInfo.fromMap(cached.data());
      } catch (_) {
        return AboutInfo.defaults;
      }
    }
  }
}
