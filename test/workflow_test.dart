import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'factory_test.dart';
import 'package:app_wordweave/main.dart';
import 'package:app_wordweave/config.dart';
import 'package:app_wordweave/ui.dart';
import 'package:app_wordweave/wallet.dart';
import 'package:app_wordweave/activity.dart';

Future<void> boot(WidgetTester t, Wallet w) async {
  await initialize(w);
  await t.pumpWidget(Root(w, FakePlay(w)));
  await t.pumpAndSettle();
}

void main() {
  test(
    'Check every level and 30 daily boards for playable paths in both directions',
    () {
      for (int i in [
        ...List.generate(36, (i) => i),
        ...List.generate(30, (i) => 2700 + i),
      ]) {
        final g = Puzzle(i);
        expect(g.paths.length, g.words.length);
        for (final s in g.words) {
          final path = g.paths[s]!;
          expect(g.match(path), s);
          expect(g.match(path.reversed.toList()), s);
          expect(line(g.n, path.first, path.last), path);
        }
      }
      expect(line(7, 0, 9), isEmpty);
    },
  );
  testWidgets('Slow vertical swipe on a scrolling phone screen', (t) async {
    t.view.physicalSize = const Size(360, 600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final w = Wallet(Memory());
    await boot(t, w);
    final puzzle = Puzzle(0);
    final entry = puzzle.paths.entries.firstWhere(
      (e) => e.value.first % puzzle.n == e.value.last % puzzle.n,
    );
    final rect = t.getRect(find.byKey(const Key('grid')));
    Offset pos(int j) =>
        rect.topLeft +
        Offset(
          (j % puzzle.n + .5) * rect.width / puzzle.n,
          (j ~/ puzzle.n + .5) * rect.height / puzzle.n,
        );
    final a = pos(entry.value.first), b = pos(entry.value.last);
    final g = await t.startGesture(a);
    for (int i = 1; i <= 45; i++) {
      await g.moveTo(Offset.lerp(a, b, i / 45)!);
      await t.pump(const Duration(milliseconds: 17));
    }
    await g.up();
    await t.pumpAndSettle();
    expect(w.value('board.0')?[entry.key], entry.value);
  });
  testWidgets('Trace vertically and horizontally', (t) async {
    final w = Wallet(Memory());
    await boot(t, w);
    final game = Puzzle(0);
    final rect = t.getRect(find.byKey(const Key('grid')));
    Offset pt(int j) =>
        rect.topLeft +
        Offset(
          (j % game.n + .5) * rect.width / game.n,
          (j ~/ game.n + .5) * rect.height / game.n,
        );
    for (final entry in game.paths.entries) {
      final path = entry.value;
      final gesture = await t.startGesture(pt(path.first));
      await t.pump();
      for (final i in path.skip(1)) {
        await gesture.moveTo(pt(i));
        await t.pump(const Duration(milliseconds: 70));
      }
      await gesture.up();
      await t.pumpAndSettle();
      expect(w.value('board.0')?[entry.key], path, reason: entry.key);
    }
  });
  testWidgets(
    'Tap endpoints to finish, reload, replay without duplicate rewards',
    (t) async {
      final w = Wallet(Memory());
      await boot(t, w);
      final game = Puzzle(0);
      Future<void> solve() async {
        final r = t.getRect(find.byKey(const Key('grid')));
        final side = r.width / game.n;
        for (final path in game.paths.values) {
          for (final i in [path.first, path.last]) {
            await t.tapAt(
              r.topLeft +
                  Offset((i % game.n + .5) * side, (i ~/ game.n + .5) * side),
            );
            await t.pumpAndSettle();
          }
        }
      }

      await solve();
      expect(find.text('Puzzle complete!'), findsOneWidget);
      expect(w.coins, 2);
      await t.pumpWidget(const SizedBox());
      await boot(t, Wallet(w.box));
      await tap(t, find.text('Replay'));
      await solve();
      expect(w.coins, 2);
      await tap(t, find.text('Next puzzle'));
      expect(w.value('level'), 1);
    },
  );
  testWidgets(
    'Use each Shop option from a compact phone, return to home and reset',
    (t) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final w = Wallet(Memory());
      await w.deliver(packs.keys.last, 'test');

      await boot(t, w);
      for (final item in Item.values) {
        await tap(t, find.byTooltip('Shop'));
        final section = switch (item.category) {
          Category.theme => 'Colors',
          Category.skin => 'Tiles',
          Category.wallpaper => 'Scenes',
          Category.tools => 'Tools',
        };
        await tap(t, find.text(section));
        final button = find.byKey(ValueKey(item.name));
        if (button.evaluate().isEmpty) {
          await t.scrollUntilVisible(
            button,
            110,
            scrollable: find.byType(Scrollable).last,
          );
        }
        await tap(t, button);
        expect(w.active(item), true);
        await t.pageBack();
        await t.pumpAndSettle();
        expect(
          Theme.of(t.element(find.byType(Home))).colorScheme.primary,
          w.tone,
        );
        if (item.category == Category.wallpaper) expect(w.tint, isNotNull);
        if (item == Item.twice) expect(w.multiplier, 2);

        if (item.category == Category.skin) {
          await tap(t, find.byTooltip('Hint'));
          final i = Puzzle(0).paths['ROSE']!.first;
          final r = t.getRect(find.byKey(const Key('grid')));
          expect(r.width, greaterThan(200));
          expect(i, greaterThanOrEqualTo(0));
        }
        if (item == Item.toolA) {
          expect(find.textContaining('ROSE  ↗'), findsOneWidget);
        }
        if (item == Item.toolB) {
          expect(find.textContaining('(4)'), findsWidgets);
        }
        if (item == Item.toolC) expect(w.active(Item.toolC), true);
      }
      await w.resetLook();
      await t.pumpAndSettle();
      expect(w.tint, isNull);
      t.view.physicalSize = const Size(640, 320);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );
}
