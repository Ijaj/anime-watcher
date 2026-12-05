import 'dart:io';

import 'package:anime_watcher/components/bulk_import_dialog.dart';
import 'package:anime_watcher/data/app_database.dart';
import 'package:anime_watcher/data/library_repository.dart';
import 'package:anime_watcher/services/mal_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fakes.dart';
import 'fakes_a12.dart';
import 'test_helpers.dart';

void main() {
  late LibraryRepository repo;

  setUpWidgetTests();

  testWidgets('bulk import reviews sub-folders and adds the chosen ones', (tester) async {
    late Directory tmp;
    await tester.runAsync(() async {
      repo = LibraryRepository(await AppDatabase.open(path: inMemoryDatabasePath));
      tmp = await Directory.systemTemp.createTemp('bulk_widget');
      for (final f in ['Frieren/01.mkv', 'Mob Psycho 100/01.mkv', 'Empty/notes.txt']) {
        await File(p.join(tmp.path, f)).create(recursive: true);
      }
    });
    addTearDown(() => tmp.deleteSync(recursive: true));
    final mal = FakeMalClient({
      'frieren': const [MalSearchResult(id: 1, title: 'Sousou no Frieren')],
    });
    await pumpApp(
      tester,
      Scaffold(
        body: BulkImportDialog(repository: repo, malClient: mal),
      ),
    );

    await tester.enterText(find.byType(TextField), tmp.path);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settleUntil(tester, find.text('Add 2 Shows'));

    expect(find.text('3 new folders'), findsOneWidget);
    expect(find.text('Sousou no Frieren'), findsOneWidget);
    expect(find.text('No metadata — add as "Mob Psycho 100"'), findsOneWidget);
    expect(find.textContaining('No video files'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Add 2 Shows'));
    List<String>? titles;
    for (var i = 0; i < 100 && (titles?.length ?? 0) < 2; i++) {
      await settle(tester, rounds: 1);
      titles = await tester.runAsync(() async => [for (final e in await repo.entries()) e.item.title]);
    }
    expect(titles, ['Mob Psycho 100', 'Sousou no Frieren']);
  });

  testWidgets('bulk import without a client ID offers Settings and adds folders without metadata', (tester) async {
    late Directory tmp;
    await tester.runAsync(() async {
      repo = LibraryRepository(await AppDatabase.open(path: inMemoryDatabasePath));
      tmp = await Directory.systemTemp.createTemp('bulk_widget_noid');
      for (final f in ['Frieren/01.mkv', 'Mob Psycho 100/01.mkv']) {
        await File(p.join(tmp.path, f)).create(recursive: true);
      }
    });
    addTearDown(() => tmp.deleteSync(recursive: true));
    final mal = NoIdMalClient();
    await pumpApp(
      tester,
      Scaffold(
        body: BulkImportDialog(repository: repo, malClient: mal),
      ),
    );

    expect(find.text('Add a MyAnimeList client ID in Settings to fetch covers and details.'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);

    await tester.enterText(find.byType(TextField), tmp.path);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settleUntil(tester, find.text('2 new folders'));

    expect(find.text('Add All Without Metadata'), findsOneWidget);
    expect(find.byIcon(Icons.search), findsNothing);
    expect(mal.searchCalls, 0);

    await tester.tap(find.text('Add All Without Metadata'));
    List<String>? titles;
    for (var i = 0; i < 100 && (titles?.length ?? 0) < 2; i++) {
      await settle(tester, rounds: 1);
      titles = await tester.runAsync(() async => [for (final e in await repo.entries()) e.item.title]);
    }
    expect(titles, ['Frieren', 'Mob Psycho 100']);
    expect(mal.searchCalls, 0);
  });
}
