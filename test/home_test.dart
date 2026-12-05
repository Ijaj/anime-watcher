import 'dart:io';

import 'package:anime_watcher/components/library_sidebar.dart';
import 'package:anime_watcher/data/app_database.dart';
import 'package:anime_watcher/data/library_repository.dart';
import 'package:anime_watcher/models/episode.dart';
import 'package:anime_watcher/models/item.dart';
import 'package:anime_watcher/pages/home.dart';
import 'package:anime_watcher/services/mal_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_helpers.dart';

void main() {
  late LibraryRepository repo;

  setUpWidgetTests();

  testWidgets('empty library shows the empty state', (tester) async {
    await tester.runAsync(() async => repo = LibraryRepository(await AppDatabase.open(path: inMemoryDatabasePath)));
    await pumpApp(tester, HomePage(repository: repo, malClient: MalClient(), autoRescan: false));

    expect(find.textContaining('Your library is empty'), findsOneWidget);
    expect(find.text('Click + to add a show folder.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('library item shows the continue shelf, then header, seasons and next-up episode', (tester) async {
    await tester.runAsync(() async {
      repo = LibraryRepository(await AppDatabase.open(path: inMemoryDatabasePath));
      final item = await repo.addItem(
        LibraryItem(
          type: MediaType.anime,
          title: 'Frieren',
          rootPath: '/frieren',
          genres: ['Adventure', 'Fantasy'],
          totalEpisodes: 28,
          score: 9.3,
          synopsis: 'An elf mage outlives her party.',
        ),
        const [
          ScannedEpisode(season: 1, number: 1, path: '/frieren/e1.mkv'),
          ScannedEpisode(season: 1, number: 2, path: '/frieren/e2.mkv'),
          ScannedEpisode(season: 0, number: 1, path: '/frieren/sp1.mkv'),
        ],
      );
      final eps = await repo.episodes(item.id!);
      await repo.setWatched(eps.first.id!, true);
      await repo.saveProgress(eps[1].id!, position: const Duration(minutes: 5), duration: const Duration(minutes: 24));
    });
    await pumpApp(tester, HomePage(repository: repo, malClient: MalClient(), autoRescan: false));

    // Nothing selected: the home view shows the continue-watching shelf.
    expect(find.text('Continue watching'), findsOneWidget);
    expect(find.text('S01E02 · 19:00 left'), findsOneWidget);
    expect(find.text('Frieren'), findsNWidgets(2)); // sidebar + shelf card
    expect(tester.takeException(), isNull);

    await tester.tap(find.descendant(of: find.byType(LibrarySidebar), matching: find.text('Frieren')));
    await settle(tester);

    expect(find.text('Continue watching'), findsNothing);
    expect(find.text('Frieren'), findsNWidgets(2)); // sidebar + header
    expect(find.text('Season 1'), findsOneWidget);
    expect(find.text('Specials'), findsOneWidget);
    expect(find.text('Continue S01E02'), findsOneWidget);
    expect(find.text('1 / 3 watched'), findsOneWidget);
    expect(find.text('05:00 / 24:00'), findsOneWidget);
    expect(find.text('Adventure'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sidebar search filters the library', (tester) async {
    await tester.runAsync(() async {
      repo = LibraryRepository(await AppDatabase.open(path: inMemoryDatabasePath));
      for (final title in ['Frieren', 'Mob Psycho 100', 'One Piece']) {
        await repo.addItem(LibraryItem(type: MediaType.anime, title: title, rootPath: '/$title'), const []);
      }
    });
    await pumpApp(tester, HomePage(repository: repo, malClient: MalClient(), autoRescan: false));

    await tester.enterText(find.widgetWithText(TextField, 'Search library'), 'psycho');
    await tester.pump();
    expect(find.text('Mob Psycho 100'), findsWidgets);
    expect(find.text('One Piece'), findsNothing);

    await tester.enterText(find.widgetWithText(TextField, 'Search library'), 'zzz');
    await tester.pump();
    expect(find.text('No shows match your search.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('startup rescan adds new files and reports it once', (tester) async {
    late Directory tmp;
    await tester.runAsync(() async {
      repo = LibraryRepository(await AppDatabase.open(path: inMemoryDatabasePath));
      tmp = await Directory.systemTemp.createTemp('rescan_widget');
      for (final f in ['Show - 01.mkv', 'Show - 02.mkv']) {
        await File(p.join(tmp.path, f)).create();
      }
      await repo.addItem(LibraryItem(type: MediaType.anime, title: 'Show', rootPath: tmp.path), [
        ScannedEpisode(season: 1, number: 1, path: p.join(tmp.path, 'Show - 01.mkv')),
      ]);
      await repo.addItem(
        LibraryItem(type: MediaType.anime, title: 'Unplugged', rootPath: p.join(tmp.path, 'nope')),
        const [ScannedEpisode(season: 1, number: 1, path: '/nope/1.mkv')],
      );
    });
    addTearDown(() => tmp.deleteSync(recursive: true));
    await pumpApp(tester, HomePage(repository: repo, malClient: MalClient()));

    final snack = find.text('Library updated in 1 show. New: 1 episode · 1 folder unavailable');
    await settleUntil(tester, snack);
    expect(snack, findsOneWidget);
    expect(find.text('0/2'), findsOneWidget, reason: 'Show now has 2 episodes');
    expect(tester.takeException(), isNull);
  });
}
