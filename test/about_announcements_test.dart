import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tic_tac_toe/screens/about_screen.dart';
import 'package:tic_tac_toe/screens/announcements_screen.dart';
import 'package:tic_tac_toe/services/about_service.dart';
import 'package:tic_tac_toe/services/announcement_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'),
            (_) async => 1);
  });

  group('AboutInfo', () {
    test('defaults are Noor Softs with the company pin', () {
      const d = AboutInfo.defaults;
      expect(d.companyName, 'Noor Softs');
      expect(d.latitude, 32.0680371); // Y
      expect(d.longitude, 72.6955344); // X
    });

    test('missing document falls back to defaults', () {
      expect(AboutInfo.fromMap(null).companyName, 'Noor Softs');
      expect(AboutInfo.fromMap(null).hasLocation, isTrue);
    });

    test('reads stored values and cleans them', () {
      final info = AboutInfo.fromMap({
        'companyName': 'Acme\u0000 Ltd',
        'version': '2.1.0',
        'website': 'http://insecure.example',
        'latitude': 10,
        'longitude': -20.5,
      });
      expect(info.companyName, 'Acme Ltd');
      expect(info.version, '2.1.0');
      expect(info.website, isEmpty, reason: 'only https links are shown');
      expect(info.latitude, 10.0);
      expect(info.longitude, -20.5);
    });

    test('a saved page without a pin has no location', () {
      final info = AboutInfo.fromMap({'companyName': 'Acme'});
      expect(info.hasLocation, isFalse);
      expect(info.googleMapsUri, isNull);
    });

    test('out-of-range coordinates are ignored', () {
      final info = AboutInfo.fromMap(
          {'companyName': 'Acme', 'latitude': 95, 'longitude': 10});
      expect(info.hasLocation, isFalse);
    });

    test('Google Maps link uses latitude,longitude', () {
      final uri = AboutInfo.defaults.googleMapsUri!;
      expect(uri.scheme, 'https');
      expect(uri.host, 'www.google.com');
      expect(uri.queryParameters['api'], '1');
      expect(uri.queryParameters['query'], '32.0680371,72.6955344');
    });
  });

  group('Announcements', () {
    Announcement a(String id, int day) => Announcement(
          id: id,
          title: 'T$id',
          message: 'M$id',
          createdAt: DateTime.utc(2026, 12, day),
        );

    test('sorted newest first', () {
      final sorted =
          AnnouncementService.sortNewestFirst([a('1', 1), a('3', 3), a('2', 2)]);
      expect(sorted.map((x) => x.id), ['3', '2', '1']);
    });

    test('unread = newer than last seen', () {
      final items = [a('3', 3), a('2', 2), a('1', 1)];
      final seen = DateTime.utc(2026, 12, 2).millisecondsSinceEpoch;
      expect(AnnouncementService.unreadSince(seen, items).map((x) => x.id),
          ['3']);
      expect(AnnouncementService.unreadSince(0, items), hasLength(3));
    });

    testWidgets('list marks new items', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: AnnouncementsScreen(
          announcements: [a('2', 2), a('1', 1)],
          unreadIds: const {'2'},
        ),
      ));
      expect(find.text('T2'), findsOneWidget);
      expect(find.text('T1'), findsOneWidget);
      expect(find.text('NEW'), findsOneWidget);
    });

    testWidgets('empty list shows a message', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: AnnouncementsScreen(announcements: [])),
      );
      expect(find.textContaining('No announcements'), findsOneWidget);
    });
  });

  group('AboutScreen', () {
    for (final size in const [Size(320, 480), Size(360, 640), Size(640, 360)]) {
      testWidgets('shows details without overflow at '
          '${size.width}x${size.height}', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        const info = AboutInfo(
          companyName: 'Noor Softs',
          description: 'We build games.',
          copyright: '© 2026 Noor Softs',
          version: '1.0.0',
          address: 'Main Road, Sargodha, Pakistan',
          email: 'info@example.com',
          latitude: 32.0680371,
          longitude: 72.6955344,
        );
        await tester.pumpWidget(MaterialApp(
          home: AboutScreen(loader: () async => info),
        ));
        await tester.pump();

        expect(find.text('Noor Softs'), findsOneWidget);
        expect(find.text('1.0.0'), findsOneWidget);
        expect(find.text('© 2026 Noor Softs'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('OPEN IN GOOGLE MAPS'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('OPEN IN GOOGLE MAPS'), findsOneWidget);
        expect(find.byTooltip('Bigger map'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('no map when no location is set', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: AboutScreen(
          loader: () async => const AboutInfo(companyName: 'Acme'),
        ),
      ));
      await tester.pump();
      expect(find.text('Acme'), findsOneWidget);
      expect(find.text('OPEN IN GOOGLE MAPS'), findsNothing);
    });
  });
}
