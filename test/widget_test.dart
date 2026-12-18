import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:dapur_luna/main.dart';
import 'package:dapur_luna/providers/cart_provider.dart';

void main() {
  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp('dapur_luna_test_');
    Hive.init(tempDir.path);
    await Hive.openBox(CartProvider.boxName);
  });

  tearDownAll(() async {
    if (Hive.isBoxOpen(CartProvider.boxName)) {
      await Hive.box(CartProvider.boxName).close();
    }
  });

  testWidgets('App smoke test - builds DapurLunaApp and settles splash', (WidgetTester tester) async {
    await tester.pumpWidget(const DapurLunaApp());
    // Advance beyond the 2500ms splash delay and animation
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();

    expect(find.byType(DapurLunaApp), findsOneWidget);
  });
}
