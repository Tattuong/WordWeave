import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:app_wordweave/config.dart';
import 'package:app_wordweave/play.dart';
import 'package:app_wordweave/wallet.dart';

import 'package:app_wordweave/activity.dart';
import 'package:app_wordweave/shop.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class Memory implements Box {
  final data = <dynamic, dynamic>{};
  @override
  dynamic get(dynamic key, {dynamic defaultValue}) => data[key] ?? defaultValue;
  @override
  Future<void> put(dynamic key, dynamic value) async {
    data[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakePlay extends Play {
  FakePlay(super.wallet);
  @override
  Future<void> refresh() async {}
}

Future<void> tap(WidgetTester t, Finder f) async {
  if (f.hitTestable().evaluate().isEmpty) {
    await t.ensureVisible(f);
  }
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  test(
    'MNG handles connection failures and disallows other packages',
    () async {
      Future<Access> flag(String data, [int code = 200]) => readFlag(
        'https://example.org/flag.json',
        client: MockClient((_) async => http.Response(data, code)),
      );
      expect(await flag('{"disable":0}'), Access.ready);
      expect(await flag('{"disable":"1"}'), Access.disabled);
      expect(await flag('{"disable":0,"id":"other"}'), Access.invalid);
      expect(await flag('{"disable":0}', 500), Access.offline);
      for (final j in ['{}', 'null', '[]', 'broken', '{"disable":2}']) {
        expect(await flag(j), Access.invalid);
      }
      expect(
        await readFlag(
          'https://example.org/flag.json',
          client: MockClient(
            (_) async => throw const SocketException('offline'),
          ),
        ),
        Access.offline,
      );
      expect(
        await readFlag(
          'https://example.org/flag.json',
          client: MockClient((_) => Completer<http.Response>().future),
          timeout: const Duration(milliseconds: 10),
        ),
        Access.timeout,
      );
    },
  );
  test('MNG and 10 pack identifiers agree with local catalog', () {
    final spec = jsonDecode(
      File('iap_config/iap_products.json').readAsStringSync(),
    );
    expect(spec['remoteConfig'], configUrl);
    expect(spec['package'], packageName);
    expect(packs.length, 10);
    expect((spec['products'] as List).map((r) => r['productId']), [
      ...packs.keys,
      rareId,
    ]);
  });
  test(
    'write, deduplicate receipts, persist items, return to default, reapply free',
    () async {
      final dir = await Directory.systemTemp.createTemp();
      Hive.init(dir.path);
      try {
        var box = await Hive.openBox('test');
        var w = Wallet(box);
        expect(await w.apply(Item.first), false);
        expect(await Future.wait([w.daily(), w.daily()]), [10, 0]);
        expect(await w.deliver(packs.keys.last, 'one'), true);
        expect(await w.deliver(packs.keys.last, 'one'), false);
        expect(await w.deliver(packs.keys.last, 'two'), true);
        expect(w.coins, 6010);
        for (final item in Item.values) {
          final before = w.coins;
          expect(await w.apply(item), true);
          await box.close();
          box = await Hive.openBox('test');
          w = Wallet(box);
          expect(w.active(item), true);
          await w.apply(item);
          expect(w.active(item), false);
          await w.apply(item);
          expect(w.active(item), true);
          expect(w.coins, before - item.price);
        }
        await w.resetLook();
        expect(w.active(Item.rare), false);
        expect(await w.deliver(rareId, 'rare'), false);
        expect(w.active(Item.rare), false);
        final clean = Wallet(Memory());
        expect(await clean.deliver(rareId, 'unlock'), true);
        expect(clean.active(Item.rare), true);
        expect(await clean.deliver(rareId, 'unlock'), false);
      } finally {
        await Hive.close();
        await dir.delete(recursive: true);
      }
    },
  );
  testWidgets(
    'Shop hides real purchases until Play returns packs, closes on disable',
    (t) async {
      final w = Wallet(Memory());
      await initialize(w);
      final p = FakePlay(w);
      await t.pumpWidget(MaterialApp(home: Scaffold(body: Shop(w, p))));
      await t.pumpAndSettle();

      expect(find.text('Buy coins'), findsNothing);
      expect(find.textContaining('Retry'), findsNothing);
      await tap(t, find.text('Daily +10'));
      await tap(t, find.byKey(const ValueKey('first')));
      expect(w.active(Item.first), true);
      p.catalog = {
        for (final id in packs.keys)
          id: ProductDetails(
            id: id,
            title: id,
            description: '',
            price: id,
            rawPrice: 1,
            currencyCode: 'USD',
          ),
      };
      p.publishAccess(Access.ready);
      await t.pumpAndSettle();
      await tap(t, find.text('Buy coins'));
      expect(find.text(packs.keys.first), findsOneWidget);
      await t.dragUntilVisible(
        find.text(packs.keys.last),
        find.byType(ListView).last,
        const Offset(0, -180),
      );
      await t.pumpAndSettle();
      p.publishAccess(Access.disabled);
      await t.pumpAndSettle();
      expect(find.text('Buy coins'), findsNothing);
      expect(find.text(packs.keys.last), findsNothing);
      await tap(t, find.byKey(const ValueKey('first')));
      expect(w.active(Item.first), false);
    },
  );
}
