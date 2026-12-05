import 'dart:io';

import 'package:anime_watcher/components/add_item_dialog.dart';
import 'package:anime_watcher/data/app_database.dart';
import 'package:anime_watcher/data/library_repository.dart';
import 'package:anime_watcher/models/item.dart';
import 'package:anime_watcher/services/mal_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_helpers.dart';

void main() {
  late LibraryRepository repo;

  setUpWidgetTests();

  testWidgets('add dialog lays out without overflow', (tester) async {
    await tester.runAsync(() async => repo = LibraryRepository(await AppDatabase.open(path: inMemoryDatabasePath)));
    await pumpApp(
      tester,
      Scaffold(
        body: AddItemDialog(repository: repo, malClient: MalClient()),
      ),
    );

    expect(find.text('Add to Library'), findsOneWidget);
    // FilledButton.icon is a private subclass on older Flutter versions, so match by `is`, not by exact type.
    final addButton = tester.widget<FilledButton>(
      find.ancestor(of: find.text('Add Without Metadata'), matching: find.byWidgetPredicate((w) => w is FilledButton)),
    );
    expect(addButton.onPressed, isNull, reason: 'nothing selected yet');
    expect(tester.takeException(), isNull);
  });

  testWidgets('without a client ID the dialog explains, offers Settings and adds without metadata', (tester) async {
    late Directory root;
    await tester.runAsync(() async {
      repo = LibraryRepository(await AppDatabase.open(path: inMemoryDatabasePath));
      root = await Directory.systemTemp.createTemp('add_dialog_test');
      final show = await Directory('${root.path}/Some Show').create();
      await File('${show.path}/Some Show - 01.mkv').writeAsBytes([0]);
    });
    addTearDown(() => root.deleteSync(recursive: true));

    final malClient = MalClient();
    expect(malClient.hasClientId, isFalse);
    LibraryItem? result;
    await pumpApp(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () async => result = await AddItemDialog.show(context, repo, malClient),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);

    expect(find.text('Add a MyAnimeList client ID in Settings to fetch covers and details.'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);
    expect(find.text('Add Without Metadata'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Show folder'), '${root.path}/Some Show');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settleUntil(tester, find.text('Video files found'));
    await settle(tester);

    // No lookup was attempted, so no error is shown besides the banner.
    expect(find.text('Add a MyAnimeList client ID in Settings to fetch covers and details.'), findsOneWidget);
    await tester.tap(find.text('Add Without Metadata'));
    await settle(tester);

    expect(result, isNotNull);
    expect(result!.title, 'Some Show');
    expect(tester.takeException(), isNull);
  });
}
