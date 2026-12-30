import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:app_wordweave/config.dart';
import 'package:app_wordweave/play.dart';
import 'package:app_wordweave/wallet.dart';
import 'package:app_wordweave/shop.dart';
import 'factory_test.dart' show FakePlay, Memory;

void main() {
  testWidgets('Shop actions share a column and scale at phone widths', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    final w = Wallet(Memory());
    final p = FakePlay(w);
    await w.daily();
    final skins = Item.values.where((item) => item.category == Category.skin);
    await w.apply(skins.first);
    for (final size in [
      (390.0, 1.0),
      (320.0, 1.0),
      (320.0, 1.8),
      (600.0, 1.2),
    ]) {
      t.view.physicalSize = Size(size.$1, 1600);
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(size.$1, 1600),
              textScaler: TextScaler.linear(size.$2),
            ),
            child: Scaffold(body: Shop(w, p)),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      final rects = [
        for (final item in skins) t.getRect(find.byKey(ValueKey(item.name))),
      ];
      for (final rect in rects) {
        expect(rect.left, closeTo(rects.first.left, 0.1));
        expect(rect.right, closeTo(rects.first.right, 0.1));
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(rect.right, lessThan(size.$1));
      }
      expect(find.text('Buy coins'), findsNothing);
    }
    p.catalog = {
      for (final id in packs.keys)
        id: ProductDetails(
          id: id,
          title: id,
          description: '',
          price: id == packs.keys.first ? '1.250.000 ₫' : '9.000 ₫',
          rawPrice: 1,
          currencyCode: 'VND',
        ),
    };
    p.publishAccess(Access.ready);
    await t.pumpAndSettle();
    await t.tap(find.text('Buy coins'));
    await t.pumpAndSettle();
    expect(find.text('1.250.000 ₫'), findsOneWidget);
    expect(t.takeException(), isNull);
    p.publishAccess(Access.disabled);
    await t.pumpAndSettle();
    expect(find.text('1.250.000 ₫'), findsNothing);
  });
}
