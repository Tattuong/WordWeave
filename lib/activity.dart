import 'coin_hud.dart';
import 'package:flutter/gestures.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'wallet.dart';
import 'play.dart';
import 'shop.dart';
import 'ui.dart';

Future<void> initialize(Wallet w) async {}

class Home extends StatefulWidget {
  final Wallet w;
  final Play p;
  const Home(this.w, this.p, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

const banks = {
  'Garden': 'ROSE LEAF VINE SEED MINT TULIP LILY DAISY',
  'Seaside': 'WAVE SAND BOAT SUN TIDE SHELL REEF FOAM',
  'Cosmos': 'STAR MOON COMET EARTH ORBIT NOVA SUN MARS',
  'Bakery': 'CAKE BREAD ROLL TART LOAF ICING DONUT FLOUR',
  'Alpine': 'PEAK SNOW SLOPE ROCK PINE TRAIL HIKE LAKE',
  'Studio': 'INK PAINT BRUSH PAPER CLAY EASEL TONE LINE',
  'Forest': 'BEAR DEER OWL FOX WOLF MOOSE HARE LYNX',
  'Rhythm': 'HARP PIANO DRUM FLUTE BASS BEAT JAZZ NOTE',
  'Market': 'APPLE PEAR PLUM KIWI MANGO LIME GRAPE PEACH',
  'Weather': 'RAIN CLOUD HAIL WIND STORM FOG FROST HEAT',
  'Journey': 'TRAIN PLANE SHIP BIKE TRAM TAXI BUS VAN',
  'River': 'FISH DUCK REED FROG BANK FLOW BROOK TROUT',
};
const modes = ['Easy', 'Classic', 'Expert'];
List<int> line(int n, int a, int b) {
  final x = b % n - a % n, y = b ~/ n - a ~/ n;
  if (x != 0 && y != 0 && x.abs() != y.abs()) return [];
  return [
    for (int i = 0; i <= max(x.abs(), y.abs()); i++)
      a + i * (x.sign + n * y.sign),
  ];
}

class Puzzle {
  final int level;
  late final int mode = level % 3;
  late final int n = 7 + mode;
  late final String topic = banks.keys.elementAt((level ~/ 3) % banks.length);
  late final List<String> words = banks[topic]!
      .split(' ')
      .take(6 + mode)
      .toList();
  late List<String> board;
  final paths = <String, List<int>>{};
  Puzzle(this.level) {
    final rng = Random(7 + level * 733);
    final dirs = [
      (1, 0),
      (0, 1),
      if (mode > 0) ...[(1, 1), (-1, 1)],
      if (mode == 2) ...[(-1, 0), (0, -1), (-1, -1), (1, -1)],
    ];
    for (int attempt = 0; attempt < 40; attempt++) {
      paths.clear();
      board = List.filled(n * n, '');
      for (final word in words) {
        final choices = <List<int>>[];
        for (final d in dirs) {
          for (int a = 0; a < n * n; a++) {
            final x = a % n + d.$1 * (word.length - 1),
                y = a ~/ n + d.$2 * (word.length - 1);
            if (x < 0 || y < 0 || x >= n || y >= n) continue;
            final ids = line(n, a, x + n * y);
            bool ok = true;
            for (int j = 0; j < ids.length; j++) {
              final ch = board[ids[j]];
              if (ch != '' && ch != word[j]) {
                ok = false;
                break;
              }
            }
            if (ok) choices.add(ids);
          }
        }
        if (choices.isEmpty) break;
        final cells = choices[rng.nextInt(choices.length)];
        paths[word] = cells;
        for (int i = 0; i < cells.length; i++) {
          board[cells[i]] = word[i];
        }
      }
      if (paths.length == words.length) break;
    }
    if (paths.length != words.length) {
      board = List.filled(n * n, '');
      paths.clear();
      for (int i = 0; i < words.length; i++) {
        final word = words[i];
        paths[word] = List.generate(word.length, (j) => i * n + j);
        for (int j = 0; j < word.length; j++) {
          board[i * n + j] = word[j];
        }
      }
    }
    for (int i = 0; i < board.length; i++) {
      if (board[i] == '') board[i] = String.fromCharCode(65 + rng.nextInt(26));
    }
  }
  String? match(List<int> path) {
    final s = path.map((i) => board[i]).join();
    final rev = s.split('').reversed.join();
    return words.where((e) => e == s || e == rev).firstOrNull;
  }
}

class _HomeState extends State<Home> {
  Wallet get w => widget.w;
  late Puzzle game = Puzzle(w.value('level') ?? 0);
  late Map found = Map.of(w.value('board.${game.level}') ?? {});
  int? anchor;
  int? pointer;
  int origin = 0;
  List<int> selected = [];
  int? hint;
  int get daily =>
      DateTime.parse(
        '${w.today}T00:00:00Z',
      ).difference(DateTime.utc(2020)).inDays +
      100;
  bool get won => found.length == game.words.length;
  Color get accent => w.active(Item.first)
      ? const Color(0xff7be2db)
      : w.active(Item.second)
      ? const Color(0xffffa8c1)
      : w.active(Item.rare)
      ? const Color(0xffffc641)
      : const Color(0xffb0da85);
  void open(int level) {
    setState(() {
      game = Puzzle(level);
      found = Map.of(w.value('board.$level') ?? {});
      anchor = null;
      hint = null;
      selected = [];
    });
    w.save('level', level);
  }

  void finish(List<int> path) {
    final word = game.match(path);
    setState(() {
      selected = [];
      anchor = null;
    });
    if (word == null || found.containsKey(word)) return;
    if (w.active(Item.toolC)) HapticFeedback.selectionClick();
    setState(() {
      found[word] = path;
      hint = null;
    });
    final level = game.level, copy = Map.of(found), complete = won;
    w.change((s, l) {
      s['app.board.$level'] = copy;
      if (complete && s['win.$level'] != true) {
        s['win.$level'] = true;
        l.insert(0, {'id': '$level', 'date': w.today});
        w.reward(s);
      }
    });
  }

  void reset() {
    final level = game.level;
    setState(() {
      found = {};
      selected = [];
      hint = null;
      anchor = null;
    });
    w.save('board.$level', {});
  }

  void levels() {
    int mode = game.mode;
    form(
      context,
      'Puzzle book',
      (c, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${w.groups.length} puzzles solved', style: txt(16, w.tone)),
          gap,
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(c);
              open(daily);
            },
            icon: const Icon(Icons.calendar_month),
            label: const Text('Daily puzzle'),
          ),
          chips(modes, modes[mode], (s) => set(() => mode = modes.indexOf(s))),
          Text(
            [
              'Across and down',
              'Includes diagonals',
              'All eight directions',
            ][mode],
          ),
          gap,
          SizedBox(
            height: 300,
            child: ListView.builder(
              itemCount: banks.length,
              itemBuilder: (_, i) {
                final id = i * 3 + mode;
                final done = w.groups.any((e) => e['id'] == '$id');
                final int count = (w.value('board.$id') ?? {}).length;
                return ListTile(
                  leading: Text(
                    '${i + 1}'.padLeft(2, '0'),
                    style: txt(17, w.tone),
                  ),
                  title: Text(banks.keys.elementAt(i)),
                  trailing: done
                      ? const Icon(Icons.verified)
                      : Text('$count / ${6 + mode}'),
                  onTap: () {
                    Navigator.pop(c);
                    open(id);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget grid(double side) {
    final n = game.n;
    int index(Offset p) =>
        (p.dx * n / side).floor().clamp(0, n - 1) +
        n * (p.dy * n / side).floor().clamp(0, n - 1);
    final done = found.values.expand<int>((v) => List<int>.from(v)).toSet();
    return SizedBox.square(
      dimension: side,
      // The board owns pointer sequences that start inside it, even slow
      // vertical strokes. Gestures in the surrounding margins still scroll.
      child: RawGestureDetector(
        gestures: <Type, GestureRecognizerFactory>{
          EagerGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                EagerGestureRecognizer.new,
                (recognizer) {},
              ),
        },
        child: Listener(
          key: const Key('grid'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if (pointer != null) return;
            pointer = event.pointer;
            origin = index(event.localPosition);
            setState(
              () => selected = anchor == null
                  ? [origin]
                  : line(n, anchor!, origin),
            );
          },
          onPointerMove: (event) {
            if (event.pointer != pointer) return;
            final last = index(event.localPosition);
            if (last != origin) anchor = null;
            final next = line(n, anchor ?? origin, last);
            if (selected.length != next.length ||
                next.isNotEmpty && selected.last != next.last) {
              setState(() => selected = next);
            }
          },
          onPointerUp: (event) {
            if (event.pointer != pointer) return;
            pointer = null;
            final last = index(event.localPosition);
            if (anchor == null && last == origin) {
              setState(() {
                anchor = origin;
                selected = [origin];
              });
            } else {
              finish(line(n, anchor ?? origin, last));
            }
          },
          onPointerCancel: (event) {
            if (event.pointer != pointer) return;
            setState(() {
              pointer = null;
              anchor = null;
              selected = [];
            });
          },
          child: Column(
            children: [
              for (int y = 0; y < n; y++)
                Expanded(
                  child: Row(
                    children: [
                      for (int x = 0; x < n; x++)
                        Expanded(
                          child: Builder(
                            builder: (_) {
                              final i = y * n + x;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 90),
                                alignment: Alignment.center,
                                margin: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: selected.contains(i)
                                      ? w.tone
                                      : done.contains(i)
                                      ? accent
                                      : hint == i
                                      ? gold
                                      : const Color(0xfffffdf1),
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x40271f00),
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  game.board[i],
                                  style: txt(
                                    side / n * .5,
                                    selected.contains(i) ? Colors.white : ink,
                                    950,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final side = min(
      492.0,
      min(
        MediaQuery.sizeOf(context).width - 32,
        max(264.0, MediaQuery.sizeOf(context).height - 303),
      ),
    );
    final count = found.length;
    return Scaffold(
      backgroundColor: Color.alphaBlend(
        w.tint?.withValues(alpha: .18) ?? Colors.transparent,
        const Color(0xffeee9d5),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Puzzles',
                  onPressed: levels,
                  icon: Icon(Icons.menu_book, color: w.tone),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      'WordWeave',
                      style: txt(24, w.tone).copyWith(
                        fontFamily: 'serif',
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ),
                CoinButton(w, () => openShop(context, w, widget.p)),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: levels,
                    icon: const Icon(Icons.expand_more),
                    label: Text(
                      '${game.topic} · ${modes[game.mode]}',
                      style: txt(17, w.tone),
                    ),
                  ),
                ),
                Text('$count / ${game.words.length}', style: txt(16)),
                IconButton(
                  tooltip: 'Hint',
                  onPressed: won
                      ? null
                      : () => setState(
                          () => hint = game
                              .paths[game.words.firstWhere(
                                (s) => !found.containsKey(s),
                              )]!
                              .first,
                        ),
                  icon: const Icon(Icons.lightbulb_outline),
                ),
              ],
            ),
            Center(child: grid(side)),
            gap,
            if (won) ...[
              Text(
                'Puzzle complete!',
                textAlign: TextAlign.center,
                style: txt(23, w.tone),
              ),
              gap,
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(onPressed: reset, child: const Text('Replay')),
                  space,
                  FilledButton(
                    onPressed: () =>
                        open((game.level + 1) % (3 * banks.length)),
                    child: const Text('Next puzzle'),
                  ),
                ],
              ),
            ] else
              Text(
                selected.isEmpty
                    ? 'Swipe a word or tap its first and last letters'
                    : selected.map((i) => game.board[i]).join('  '),
                textAlign: TextAlign.center,
                style: txt(14, w.tone),
              ),
            gap,
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 10,
              children: [
                for (final word in game.words)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: found.containsKey(word) ? accent : Colors.white70,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      word +
                          (w.active(Item.toolA) && !found.containsKey(word)
                              ? '  ↗${game.paths[word]!.first ~/ game.n + 1}:${game.paths[word]!.first % game.n + 1}'
                              : '') +
                          (w.active(Item.toolB) ? '  (${word.length})' : ''),
                      style: txt(14, w.tone).copyWith(
                        decoration: found.containsKey(word)
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            if (w.active(Item.toolA))
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  '↗  Starting row and column',
                  textAlign: TextAlign.center,
                ),
              ),
            gap,
            Center(
              child: TextButton.icon(
                onPressed: levels,
                icon: const Icon(Icons.emoji_events_outlined),
                label: Text('${w.groups.length} solved • Puzzle book'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
