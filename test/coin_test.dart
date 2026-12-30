import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:app_wordweave/main.dart';
import 'package:app_wordweave/wallet.dart';
import 'package:app_wordweave/config.dart';
import 'package:app_wordweave/shop.dart';
import 'package:app_wordweave/play.dart';
import 'package:app_wordweave/activity.dart' show initialize;

class _Box implements Box {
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

class _Offline extends Play {
  _Offline(super.wallet);
  @override
  Future<void> refresh() async {}
}

void main() {
  testWidgets('Coin balance links to Shop and reports only new credits', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 800);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final w = Wallet(_Box());
    await initialize(w);
    final sku = packs.keys.first;
    await w.deliver(sku, 'earlier');
    await t.pumpWidget(Root(w, _Offline(w)));
    await t.pump();
    final button = find.byKey(const Key('coin-shop'));
    final notice = find.byKey(const Key('coin-gain'));
    expect(t.getCenter(button).dx, greaterThan(230));
    expect(t.getCenter(button).dy, lessThan(120));
    expect(
      find.descendant(of: button, matching: find.text('${w.coins}')),
      findsOneWidget,
    );
    expect(notice, findsNothing);
    final reward = await w.daily();
    await t.pump();
    expect(t.widget<Text>(notice).data, '+$reward coins');
    expect(
      find.descendant(of: button, matching: find.text('${w.coins}')),
      findsOneWidget,
    );
    await t.tap(button);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(Shop), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    expect(notice, findsNothing);
    expect(await w.daily(), 0);
    await w.apply(Item.values.first);
    await t.pump();
    expect(notice, findsNothing);
    expect(await w.deliver(sku, 'new'), isTrue);
    await t.pump();
    expect(t.widget<Text>(notice).data, '+${packs[sku]} coins');
    await t.pump(const Duration(seconds: 3));
    expect(await w.deliver(sku, 'new'), isFalse);
    await t.pump();
    expect(notice, findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
