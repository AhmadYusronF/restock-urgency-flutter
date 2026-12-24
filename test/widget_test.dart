import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restock_urgency/core/sugeno_engine.dart';
import 'package:restock_urgency/data/evaluation_db.dart';
import 'package:restock_urgency/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late SugenoEngine engine;
  late EvaluationDb db;

  setUpAll(() async {
    sqfliteFfiInit();
    final jsonStr = File('assets/rules/rules_sugeno_v2.json').readAsStringSync();
    engine = SugenoEngine.fromJsonString(jsonStr);
    final rawDb = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    db = await EvaluationDb.fromDatabase(rawDb);
  });

  tearDownAll(() async {
    await db.close();
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets(
      '3-tab Dir F3 flow renders cleanly at 360dp width and ${scale}x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        await tester.pumpWidget(
          RestockUrgencyApp(
            engine: engine,
            db: db,
            checksumReport: const ChecksumReport(ok: true, releaseTag: 'v2.0.0'),
          ),
        );
        await tester.pumpAndSettle();

        // Screen 1: Kalkulator
        expect(find.text('Restock Urgency'), findsOneWidget);
        expect(find.text('Hitung Urgensi'), findsOneWidget);
        expect(find.text('Reset'), findsOneWidget);
        expect(find.textContaining('CAT_05'), findsNothing);

        // Open Result Modal
        await tester.tap(find.text('Hitung Urgensi'));
        await tester.pumpAndSettle();
        expect(find.text('Hasil Evaluasi'), findsOneWidget);
        expect(find.text('Tutup'), findsOneWidget);
        expect(find.text('Kenapa skor ini?'), findsOneWidget);
        expect(find.text('Beli Bal'), findsWidgets);
        expect(find.text('69,57'), findsOneWidget);
        expect(find.textContaining('CAT_05'), findsNothing);

        // Close Result Modal
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        // Switch to Riwayat tab
        await tester.tap(find.text('Riwayat'));
        await tester.pumpAndSettle();
        expect(find.text('Riwayat Lokal'), findsOneWidget);
        expect(find.text('Hapus Semua'), findsOneWidget);
        expect(find.textContaining('CAT_05'), findsNothing);

        // Switch to Tentang tab
        await tester.tap(find.text('Tentang'));
        await tester.pumpAndSettle();
        expect(find.text('Android 10+ (API 29)'), findsOneWidget);
        expect(find.text('v2.0.0'), findsOneWidget);
        expect(find.text('Syarat Penggunaan (ToS)'), findsOneWidget);
        expect(find.text('Kebijakan Privasi'), findsOneWidget);
        expect(find.textContaining('CAT_05'), findsNothing);
      },
    );
  }
}
