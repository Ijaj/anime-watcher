import 'package:anime_watcher/components/add_item_dialog.dart';
import 'package:anime_watcher/data/app_database.dart';
import 'package:anime_watcher/data/library_repository.dart';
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
}
