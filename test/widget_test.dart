import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:her_little_world/content.dart';
import 'package:her_little_world/main.dart';
import 'package:her_little_world/screens/garden_screen.dart';
import 'package:her_little_world/screens/hub_screen.dart';
import 'package:her_little_world/screens/playlist_screen.dart';
import 'package:her_little_world/screens/treehouse_screen.dart';
import 'package:her_little_world/screens/starry_hill_screen.dart';
import 'package:her_little_world/screens/finale_screen.dart';
import 'package:her_little_world/widgets/media_access_gate.dart';
import 'package:her_little_world/state/journey_state.dart';
import 'package:her_little_world/services/media_catalog.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App renders the gift screen smoke test',
      (WidgetTester tester) async {
    await tester.pumpWidget(const HerLittleWorldApp());
    // pump once to build the initial frame (repeating animations prevent
    // pumpAndSettle from completing).
    await tester.pump();

    expect(find.text(AppContent.herName), findsOneWidget);
    expect(find.text('a tiny world I built, just for you'), findsOneWidget);
  });

  testWidgets('tapping the gift opens the hub', (WidgetTester tester) async {
    await tester.pumpWidget(const HerLittleWorldApp());
    await tester.pump();

    await tester.tap(find.byKey(const Key('gift_box')));
    // Let the gift-box open animation run and the page transition finish.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(find.text('Welcome to your little world'), findsOneWidget);
  });

  group('Hub', () {
    Widget hubApp(JourneyState state) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: state),
            ChangeNotifierProvider(create: (_) => MediaCatalog()),
          ],
          child: const MaterialApp(home: HubScreen()),
        );

    testWidgets('surprise node is locked until all three chapters are done',
        (WidgetTester tester) async {
      await tester.pumpWidget(hubApp(JourneyState()));
      await tester.pump();

      expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
      expect(find.byIcon(Icons.cake_rounded), findsNothing);
    });

    testWidgets('tapping the locked surprise shows the hint',
        (WidgetTester tester) async {
      await tester.pumpWidget(hubApp(JourneyState()));
      await tester.pump();

      await tester.tap(find.text('The Surprise'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('finish the Garden, Treehouse & Starry Hill first'),
        findsOneWidget,
      );
    });

    testWidgets('surprise unlocks when all three chapters are done',
        (WidgetTester tester) async {
      final state = JourneyState()
        ..completeGarden()
        ..completeTreehouse()
        ..completeStarryHill();
      await tester.pumpWidget(hubApp(state));
      await tester.pump();

      expect(find.byIcon(Icons.lock_rounded), findsNothing);
      expect(find.byIcon(Icons.cake_rounded), findsOneWidget);
    });
  });

  group('Garden', () {
    testWidgets('tapping a flower reveals its memory card',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => JourneyState()),
            ChangeNotifierProvider(create: (_) => MediaCatalog()),
          ],
          child: const MaterialApp(home: GardenScreen()),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('flower_0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        find.text(AppContent.gardenMemories.first.message),
        findsOneWidget,
      );
    });
  });

  group('Playlist', () {
    testWidgets('shows the empty note when the cloud list is empty',
        (WidgetTester tester) async {
      final catalog = MediaCatalog()..playlist = const [];
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: catalog,
          child: const MaterialApp(home: PlaylistScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('the soundtrack of us'), findsOneWidget);
      expect(
        find.text('the playlist hasn\u2019t been filled yet'),
        findsOneWidget,
      );
    });

    testWidgets('renders a track from the cloud playlist',
        (WidgetTester tester) async {
      final catalog = MediaCatalog();
      catalog.playlist = const [
        PlaylistTrack(
          title: 'our song',
          artist: 'for you',
          audioUrl: 'https://example.com/songs/our_song.mp3',
          duration: Duration(minutes: 3),
        ),
      ];
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: catalog,
          child: const MaterialApp(home: PlaylistScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('our song'), findsWidgets);
      expect(find.text('for you'), findsWidgets);
      // Player controls should be present.
      expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    });
  });

  group('JourneyState', () {
    test('all chapters must be complete before the finale unlocks', () {
      final state = JourneyState()..completeGarden();
      expect(state.allChaptersDone, isFalse);

      state
        ..completeTreehouse()
        ..completeStarryHill();
      expect(state.allChaptersDone, isTrue);
    });

    test('completed chapters persist across new instances', () async {
      final first = JourneyState();
      first
        ..completeGarden()
        ..completeTreehouse();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final second = JourneyState();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(second.gardenVisited, isTrue);
      expect(second.treehouseVisited, isTrue);
      expect(second.starryHillVisited, isFalse);
    });

    test('reset clears persisted chapters', () async {
      final state = JourneyState()
        ..completeGarden()
        ..completeStarryHill();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      await state.reset();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final fresh = JourneyState();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(fresh.allChaptersDone, isFalse);
    });
  });

  group('Treehouse', () {
    testWidgets('lights windows and reveals memory card',
        (WidgetTester tester) async {
      final journey = JourneyState();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: journey),
            ChangeNotifierProvider(create: (_) => MediaCatalog()),
          ],
          child: const MaterialApp(home: TreehouseScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('The Treehouse'), findsOneWidget);
      expect(find.text('0 / 5 lit'), findsOneWidget);

      final windowFinder = find.byKey(const ValueKey('window_0'));
      expect(windowFinder, findsOneWidget);

      await tester.tap(windowFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(journey.getOrInitTreehouseLit(5)[0], isTrue);
    });
  });

  group('Starry Hill', () {
    testWidgets('16-tap constellation reveal completes chapter',
        (WidgetTester tester) async {
      final journey = JourneyState();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: journey,
          child: const MaterialApp(home: StarryHillScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('Starry Hill'), findsOneWidget);
      expect(find.text(AppContent.constellationMessage), findsNothing);

      for (int i = 0; i < 16; i++) {
        await tester.tap(find.byKey(const Key('starry_hill_tap')));
        await tester.pump(const Duration(milliseconds: 50));
      }

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 1000));

      expect(journey.starryHillVisited, isTrue);
      expect(find.text(AppContent.constellationMessage), findsOneWidget);
    });
  });

  group('Finale', () {
    testWidgets('blows candle on long press and reveals celebration',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => JourneyState(),
          child: const MaterialApp(home: FinaleScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('Make a wish...'), findsOneWidget);

      final candleFinder = find.byKey(const Key('candle_gesture'));
      expect(candleFinder, findsOneWidget);

      final gesture = await tester.startGesture(tester.getCenter(candleFinder));
      // Trigger onLongPressStart
      await tester.pump(const Duration(milliseconds: 600));
      // Advance past the 1600ms blow duration
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await gesture.up();
      await tester.pump();

      // Allow the 1200ms delay to finish and show the message screen.
      for (int i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text(AppContent.surpriseMessage), findsOneWidget);

      // After the message screen, the video stage starts. In tests the
      // video plugin is missing, so it finishes at once and opens the finale.
      for (int i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text(AppContent.finaleTitle), findsOneWidget);
      expect(find.text(AppContent.herName), findsOneWidget);
    });
  });

  group('MediaAccessGate', () {
    testWidgets('renders child directly when remote is disabled',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => MediaCatalog(),
          child: const MaterialApp(
            home: MediaAccessGate(
              child: Text('Protected Content'),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Protected Content'), findsOneWidget);
    });

    testWidgets('bypassing gate renders child', (WidgetTester tester) async {
      final catalog = MediaCatalog();
      catalog.continueWithoutCloud();

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: catalog,
          child: const MaterialApp(
            home: MediaAccessGate(
              child: Text('Protected Content'),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Protected Content'), findsOneWidget);
    });
  });
}