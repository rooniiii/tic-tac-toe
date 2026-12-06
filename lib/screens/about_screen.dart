import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/about_service.dart';
import '../services/audio_service.dart';
import '../theme/app_theme.dart';

/// About the company: name, details, contact, address and a map with the
/// company's pin. All of it is set by admins in the Admin app.
class AboutScreen extends StatefulWidget {
  /// Loads the details; tests pass a fake that needs no Firebase.
  final Future<AboutInfo> Function()? loader;

  const AboutScreen({super.key, this.loader});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late Future<AboutInfo> _info = _load();

  Future<AboutInfo> _load() =>
      (widget.loader ?? AboutService.instance.load)();

  Future<void> _refresh() async {
    final future = _load();
    setState(() => _info = future);
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        foregroundColor: AppTheme.neonCyan,
        title: const Text(
          'ABOUT',
          style: TextStyle(
            color: AppTheme.neonCyan,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: FutureBuilder<AboutInfo>(
        future: _info,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.neonCyan),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: _AboutBody(info: snapshot.data!),
          );
        },
      ),
    );
  }
}

/// Opens [uri] outside the game (Google Maps app or browser).
Future<void> _openExternal(BuildContext context, Uri uri) async {
  AudioService.playButtonSound();
  bool opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open the link on this device.')),
    );
  }
}

class _AboutBody extends StatelessWidget {
  final AboutInfo info;

  const _AboutBody({required this.info});

  Widget _card({required Color color, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0x33203A8F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 1.5),
        boxShadow: [BoxShadow(color: color.withAlpha(60), blurRadius: 12)],
      ),
      child: child,
    );
  }

  Widget _row(IconData icon, Color color, String label, String value,
      {VoidCallback? onTap}) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  value,
                  onTap: onTap,
                  style: TextStyle(
                    color: onTap == null ? Colors.white : AppTheme.neonCyan,
                    fontSize: 14,
                    decoration: onTap == null ? null : TextDecoration.underline,
                    decorationColor: AppTheme.neonCyan,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: '$label: $value',
      button: onTap != null,
      excludeSemantics: true,
      child: content,
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = <Widget>[
      if (info.version.isNotEmpty)
        _row(Icons.new_releases_outlined, AppTheme.neonYellow, 'Version',
            info.version),
      if (info.copyright.isNotEmpty)
        _row(Icons.copyright, AppTheme.neonYellow, 'Copyright',
            info.copyright),
      if (info.email.isNotEmpty)
        _row(Icons.email_outlined, AppTheme.neonPink, 'Email', info.email),
      if (info.phone.isNotEmpty)
        _row(Icons.phone_outlined, AppTheme.neonPink, 'Phone', info.phone),
      if (info.website.isNotEmpty)
        _row(
          Icons.language,
          AppTheme.neonPink,
          'Website',
          info.website,
          onTap: () => _openExternal(context, Uri.parse(info.website)),
        ),
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _card(
                  color: AppTheme.neonCyan,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: AppTheme.neonPink, width: 2),
                        ),
                        child: const Icon(
                          Icons.business,
                          color: AppTheme.neonPink,
                          size: 36,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        info.companyName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppTheme.neonCyan,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (info.description.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          info.description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _card(
                    color: AppTheme.neonYellow,
                    child: Column(children: details),
                  ),
                ],
                if (info.address.isNotEmpty || info.hasLocation) ...[
                  const SizedBox(height: 14),
                  _card(
                    color: AppTheme.neonPink,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (info.address.isNotEmpty)
                          _row(Icons.place_outlined, AppTheme.neonPink,
                              'Address', info.address),
                        if (info.hasLocation) ...[
                          const SizedBox(height: 8),
                          _LocationMap(info: info),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The map window on the About page, with buttons to make it bigger and to
/// open the location in Google Maps.
class _LocationMap extends StatelessWidget {
  final AboutInfo info;

  const _LocationMap({required this.info});

  void _openFullScreen(BuildContext context) {
    AudioService.playButtonSound();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CompanyMapScreen(info: info)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'Map showing ${info.companyName}. Double tap to enlarge.',
          button: true,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 230,
              child: Stack(
                children: [
                  CompanyMap(
                    info: info,
                    // Inside a scrolling page: zoom only, so dragging still
                    // scrolls the page. The big map allows everything.
                    interactiveFlags:
                        InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom,
                    onTap: () => _openFullScreen(context),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: AppTheme.background.withAlpha(210),
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Bigger map',
                        icon: const Icon(
                          Icons.fullscreen,
                          color: AppTheme.neonCyan,
                        ),
                        onPressed: () => _openFullScreen(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        OpenInGoogleMapsButton(info: info),
      ],
    );
  }
}

/// "Open in Google Maps": the Google Maps app if installed, else browser.
class OpenInGoogleMapsButton extends StatelessWidget {
  final AboutInfo info;

  const OpenInGoogleMapsButton({super.key, required this.info});

  @override
  Widget build(BuildContext context) {
    final uri = info.googleMapsUri;
    return SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        onPressed: uri == null ? null : () => _openExternal(context, uri),
        icon: const Icon(Icons.map_outlined, color: AppTheme.neonCyan),
        label: const Text(
          'OPEN IN GOOGLE MAPS',
          style: TextStyle(
            color: AppTheme.neonCyan,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppTheme.neonCyan, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

/// OpenStreetMap map with the company pin.
class CompanyMap extends StatelessWidget {
  final AboutInfo info;
  final int interactiveFlags;
  final VoidCallback? onTap;
  final MapController? controller;

  static const double zoom = 15;

  const CompanyMap({
    super.key,
    required this.info,
    this.interactiveFlags = InteractiveFlag.all,
    this.onTap,
    this.controller,
  });

  LatLng get point => LatLng(info.latitude!, info.longitude!);

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: point,
        initialZoom: zoom,
        interactionOptions: InteractionOptions(flags: interactiveFlags),
        onTap: onTap == null ? null : (_, _) => onTap!(),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.tic_tac_toe',
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: point,
              width: 48,
              height: 48,
              alignment: Alignment.topCenter,
              child: const Icon(
                Icons.location_on,
                color: AppTheme.neonPink,
                size: 48,
                shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
              ),
            ),
          ],
        ),
        SimpleAttributionLayer.singleLink(
          text: '© OpenStreetMap contributors',
        ),
      ],
    );
  }
}

/// The bigger map window: full screen, drag and zoom freely.
class CompanyMapScreen extends StatefulWidget {
  final AboutInfo info;

  const CompanyMapScreen({super.key, required this.info});

  @override
  State<CompanyMapScreen> createState() => _CompanyMapScreenState();
}

class _CompanyMapScreenState extends State<CompanyMapScreen> {
  final MapController _controller = MapController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        foregroundColor: AppTheme.neonCyan,
        title: Text(
          info.companyName,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppTheme.neonCyan),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                CompanyMap(info: info, controller: _controller),
                Positioned(
                  right: 12,
                  bottom: 36,
                  child: FloatingActionButton.small(
                    heroTag: 'recenter',
                    tooltip: 'Back to company location',
                    backgroundColor: AppTheme.background,
                    onPressed: () => _controller.move(
                      LatLng(info.latitude!, info.longitude!),
                      CompanyMap.zoom,
                    ),
                    child: const Icon(
                      Icons.my_location,
                      color: AppTheme.neonCyan,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (info.address.isNotEmpty) ...[
                    Text(
                      info.address,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 10),
                  ],
                  OpenInGoogleMapsButton(info: info),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
