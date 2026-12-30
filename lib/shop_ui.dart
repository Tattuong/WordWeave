import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'config.dart';
import 'wallet.dart';
import 'play.dart';

const _ink = Color(0xff192738),
    _muted = Color(0xff566478),
    _gold = Color(0xffffd36a);
Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
TextStyle _label(double size, [Color color = _ink, int weight = 800]) =>
    TextStyle(
      color: color,
      fontSize: size,
      height: 1.22,
      fontWeight: FontWeight.values[weight ~/ 100 - 1],
      fontVariations: [FontVariation('wght', weight.toDouble())],
    );
double _scale(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14) / 14;
Color _deep(Color c) =>
    c.computeLuminance() > .17 ? _mix(c, Colors.black, .35) : c;

/// A shared row rule for both coin actions and localized Google Play prices.
class _Offer extends StatelessWidget {
  const _Offer(this.preview, this.details, this.action, {required this.width});
  final Widget preview, details, action;
  final double width;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final stacked = box.maxWidth < width + 152 || _scale(context) > 1.26;
      final line = Row(
        children: [
          preview,
          const SizedBox(width: 12),
          Expanded(child: details),
          if (!stacked) ...[
            const SizedBox(width: 8),
            SizedBox(width: width, child: action),
          ],
        ],
      );
      return stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [line, const SizedBox(height: 10), action],
            )
          : line;
    },
  );
}

class ShopCatalog extends StatelessWidget {
  const ShopCatalog({
    super.key,
    required this.wallet,
    required this.play,
    required this.tone,
    required this.earn,
    required this.tabs,
    required this.selected,
    required this.onTab,
    required this.preview,
    required this.items,
    required this.choose,
    required this.topUp,
    required this.singleTitle,
    this.rewards,
    this.footer = const [],
    this.showReset = true,
  });
  final Wallet wallet;
  final Play play;
  final Color tone;
  final String earn, singleTitle;
  final int? rewards;
  final Map<Category, (String, IconData)> tabs;
  final Category selected;
  final ValueChanged<Category> onTab;
  final Widget Function(Item) preview;
  final List<Item> items;
  final ValueChanged<Item> choose;
  final VoidCallback topUp;
  final List<Widget> footer;
  final bool showReset;
  @override
  Widget build(BuildContext context) {
    final accent = _deep(tone);
    final scale = _scale(context);
    final owned = items.where(wallet.owns).length;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
          children: [
            _balance(accent),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, box) {
                final columns = box.maxWidth < 270 * scale ? 2 : 4;
                return Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final tab in tabs.entries)
                      SizedBox(
                        width: (box.maxWidth - (columns - 1) * 6) / columns,
                        child: _tab(tab.key, tab.value, accent),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 4,
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  selected == Category.tools ? 'Upgrades' : 'Collection',
                  style: _label(19, _ink, 900),
                ),
                Text(
                  '$owned of ${items.length} owned',
                  style: _label(13, _muted, 700),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final item in items) _tile(item, accent, scale),
            if (showReset)
              TextButton.icon(
                onPressed: wallet.resetLook,
                icon: const Icon(Icons.restart_alt_rounded, size: 19),
                label: const Text('Reset appearance'),
              ),
            if (play.enabled && play.catalog.isNotEmpty && !play.refreshing)
              TextButton(
                onPressed: play.busy ? null : () => play.restore(),
                child: const Text('Restore purchases'),
              ),
            ...footer,
          ],
        ),
      ),
    );
  }

  Widget _balance(Color color) {
    final count = rewards;
    final buy = play.canBuy && !play.refreshing;
    final claimed = wallet.claimed;
    final mint = _mix(color, Colors.white, .83);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _mix(color, Colors.black, .22),
            color,
            _mix(color, const Color(0xff209a93), .40),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: .16),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            const Positioned(
              top: 0,
              right: 0,
              child: IgnorePointer(
                child: CustomPaint(size: Size(128, 103), painter: _Treasure()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 101),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Your balance', style: _label(13, mint, 800)),
                        const SizedBox(height: 3),
                        FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Text(
                            wallet.coins == 1
                                ? '1 coin'
                                : '${wallet.coins} coins',
                            style: _label(32, Colors.white, 900),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 13),
                  Text(earn, style: _label(14, Colors.white, 700)),
                  if (count != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            '$count/40 rewards today',
                            style: _label(12, mint, 800),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: count / 40,
                            minHeight: 5,
                            borderRadius: BorderRadius.circular(6),
                            color: _gold,
                            backgroundColor: Colors.white24,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (c, b) {
                      final split = buy && b.maxWidth >= 280 * _scale(c);
                      final daily = FilledButton(
                        onPressed: claimed ? null : wallet.daily,
                        style: !claimed
                            ? _style(_gold, _ink)
                            : _style(_gold, _ink).copyWith(
                                backgroundColor: const WidgetStatePropertyAll(
                                  Colors.white12,
                                ),
                                foregroundColor: const WidgetStatePropertyAll(
                                  Colors.white,
                                ),
                              ),
                        child: _actionText(
                          claimed
                              ? Icons.check_circle_outline
                              : Icons.card_giftcard_rounded,
                          claimed
                              ? 'Collected'
                              : 'Daily +${10 * wallet.multiplier}',
                        ),
                      );
                      final add = FilledButton(
                        style: _style(Colors.white, color),
                        onPressed: play.busy ? null : topUp,
                        child: _actionText(
                          Icons.add_circle_outline_rounded,
                          play.catalog.keys.any(packs.containsKey)
                              ? 'Buy coins'
                              : singleTitle,
                        ),
                      );
                      if (!buy) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: daily,
                        );
                      }
                      if (split) {
                        return Row(
                          children: [
                            Expanded(child: daily),
                            const SizedBox(width: 9),
                            Expanded(child: add),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [daily, const SizedBox(height: 8), add],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionText(IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 19),
      const SizedBox(width: 7),
      Flexible(child: Text(label, textAlign: TextAlign.center)),
    ],
  );
  Widget _tab(Category key, (String, IconData) data, Color accent) {
    final active = key == selected;
    final color = active ? accent : _muted;
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(
            color: active ? accent : const Color(0xffe1e6ed),
            width: active ? 1.6 : 1,
          ),
        ),
        color: active ? _mix(Colors.white, accent, .10) : Colors.white,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () => onTab(key),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
            child: Column(
              children: [
                Icon(data.$2, size: 22, color: color),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    data.$1,
                    style: _label(13, color, active ? 900 : 700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(Item item, Color accent, double scale) {
    final active = wallet.active(item), owned = wallet.owns(item);
    final action = active
        ? (selected == Category.tools ? 'Turn off' : 'Use default')
        : owned
        ? 'Apply'
        : '${item.price} coins';
    final fg = active ? Colors.white : accent;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: active ? accent : const Color(0xffe5e9ee),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: .045),
            offset: const Offset(0, 3),
            blurRadius: 8,
          ),
        ],
      ),
      child: _Offer(
        preview(item),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (active) Text('In use', style: _label(12, accent)),
            Text(item.title, style: _label(16, _ink, 900)),
            const SizedBox(height: 3),
            Text(item.description, style: _label(13, _muted, 600)),
          ],
        ),
        Semantics(
          label: item.title,
          child: FilledButton(
            key: ValueKey(item.name),
            onPressed: () => choose(item),
            style: _style(
              active ? accent : _mix(Colors.white, accent, owned ? 0.15 : .085),
              fg,
            ),
            child: Text(action, textAlign: TextAlign.center),
          ),
        ),
        width: 106 * scale.clamp(1, 1.26),
      ),
    );
  }
}

ButtonStyle _style(Color bg, Color fg) => FilledButton.styleFrom(
  foregroundColor: fg,
  backgroundColor: bg,
  minimumSize: const Size(48, 48),
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  textStyle: _label(14, fg, 900),
);

class PackCatalog extends StatelessWidget {
  const PackCatalog(
    this.wallet,
    this.play,
    this.special,
    this.sku, {
    super.key,
  });
  final Wallet wallet;
  final Play play;
  final Item special;
  final String sku;
  @override
  Widget build(BuildContext context) {
    final accent = _deep(Theme.of(context).colorScheme.primary);
    final scale = _scale(context);
    final offers = [
      for (final id in packs.keys)
        if (play.catalog.containsKey(id)) id,
      if (!wallet.owns(special) && play.catalog.containsKey(sku)) sku,
    ];
    final hasCoins = offers.any(packs.containsKey);
    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .74,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    hasCoins ? 'Buy coins' : special.title,
                    style: _label(24, _ink, 900),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Text('Balance · ${wallet.coins} coins', style: _label(14, accent)),
            const SizedBox(height: 12),
            if (play.busy || play.refreshing) const LinearProgressIndicator(),
            for (final id in offers)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: _mix(Colors.white, accent, .13)),
                ),
                child: _Offer(
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: id == sku
                          ? _mix(Colors.white, accent, .10)
                          : const Color(0xfffff1d2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      id == sku
                          ? Icons.auto_awesome_rounded
                          : Icons.paid_rounded,
                      color: id == sku ? accent : const Color(0xffba7000),
                    ),
                  ),
                  Text(
                    id == sku
                        ? '${special.title} · one time'
                        : '${packs[id]} coins',
                    style: _label(16),
                  ),
                  FilledButton(
                    style: _style(accent, Colors.white),
                    onPressed: play.busy || play.refreshing
                        ? null
                        : () => play.buy(id),
                    child: Text(
                      play.catalog[id]!.price,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  width: 116 * scale.clamp(1, 1.26),
                ),
              ),
            if (hasCoins)
              Text(
                'Coin packs can be purchased again. Coins stay on this device.',
                style: _label(13, _muted, 600),
              ),
          ],
        ),
      ),
    );
  }
}

class _Treasure extends CustomPainter {
  const _Treasure();
  @override
  void paint(Canvas c, Size size) {
    final p = Paint();
    for (final r in [45.0, 61.0, 77.0]) {
      c.drawCircle(
        const Offset(88, 15),
        r,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white12,
      );
    }
    p.style = PaintingStyle.fill;
    void star(Offset at, double radius, Color color, int arms) {
      final shape = Path();
      for (int i = 0; i < arms * 2; i++) {
        final a = i * math.pi / arms - math.pi / 2;
        final r = i.isEven ? radius : radius * (arms == 4 ? 0.3 : .55);
        final xy = at + Offset(math.cos(a) * r, math.sin(a) * r);
        if (i == 0) {
          shape.moveTo(xy.dx, xy.dy);
        } else {
          shape.lineTo(xy.dx, xy.dy);
        }
      }
      c.drawPath(shape..close(), p..color = color);
    }

    c.translate(6, 0);
    c.scale(.91);
    c.drawOval(
      Rect.fromCenter(center: const Offset(67, 80), width: 89, height: 13),
      p..color = Colors.black12,
    );
    for (int i = 0; i < 4; i++) {
      final y = 74.0 - 7 * i;
      for (final (lift, color) in [
        (5.0, 0xffb86213),
        (3.0, 0xfff99b21),
        (0.0, 0xffffdf73),
      ]) {
        c.drawOval(
          Rect.fromCenter(center: Offset(80, y + lift), width: 49, height: 15),
          p..color = Color(color),
        );
      }
    }
    c.save();
    c.translate(49, 55);
    c.rotate(-.25);
    c.scale(.9, 1);
    c.drawCircle(const Offset(3, 4), 24, p..color = const Color(0xffc46d12));
    c.drawCircle(Offset.zero, 24, p..color = const Color(0xffffed9c));
    c.drawCircle(Offset.zero, 21, p..color = const Color(0xffe8921a));
    c.drawCircle(const Offset(0, 1.8), 20, p..color = const Color(0xffffbc32));
    star(const Offset(0, 2), 15, const Color(0xffd68015), 5);
    star(Offset.zero, 15, const Color(0xffffed9c), 5);
    c.restore();
    star(const Offset(81, 24), 10, _gold, 4);
    star(const Offset(106, 37), 5, Colors.white, 4);
    star(const Offset(18, 63), 5, Colors.white, 4);
  }

  @override
  bool shouldRepaint(_Treasure old) => false;
}

/// Show each finish before the user spends coins.
class Finish extends StatelessWidget {
  const Finish(
    this.color,
    this.icon, {
    super.key,
    this.dial = false,
    this.scene = false,
    this.swatch = false,
    this.needle = 0,
  });
  final Color color;
  final IconData icon;
  final bool dial, scene, swatch;
  final int needle;
  @override
  Widget build(BuildContext context) {
    final light = _mix(Colors.white, color, .19);
    final dark = _deep(color);
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: SizedBox.square(
        dimension: 54,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [light, _mix(Colors.white, color, .43)],
            ),
          ),
          child: dial || scene || swatch
              ? CustomPaint(painter: _FinishArt(color, dial, scene, needle))
              : Center(child: Icon(icon, size: 30, color: dark)),
        ),
      ),
    );
  }
}

class _FinishArt extends CustomPainter {
  const _FinishArt(this.color, this.dial, this.scene, this.needle);
  final Color color;
  final bool dial, scene;
  final int needle;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    final dark = _mix(color, _ink, .68);
    canvas.scale(size.width / 54, size.height / 54);
    if (dial) {
      canvas.translate(27, 27);
      canvas.drawCircle(Offset.zero, 22, p..color = dark);
      canvas.drawCircle(Offset.zero, 18, p..color = _ink);
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: 19.5),
        -math.pi / 2,
        3.9 + needle * .85,
        false,
        p
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3.5
          ..color = color,
      );
      for (int n = 0; n < 12; n++) {
        canvas.drawLine(
          const Offset(0, -14),
          Offset(0, n % 3 == 0 ? -10 : -12),
          p
            ..strokeWidth = 1.4
            ..color = Colors.white70,
        );
        canvas.rotate(math.pi / 6);
      }
      canvas.rotate(.66 + needle * .52);
      canvas.drawLine(
        Offset.zero,
        const Offset(0, -11),
        p
          ..color = Colors.white
          ..strokeWidth = 2.3,
      );
      canvas.drawCircle(
        Offset.zero,
        3,
        p
          ..style = PaintingStyle.fill
          ..color = color,
      );
    } else if (scene) {
      canvas.drawRect(
        Offset.zero & const Size(54, 54),
        p
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color, _mix(color, Colors.white, .68)],
          ).createShader(const Rect.fromLTWH(0, 0, 54, 54)),
      );
      p.shader = null;
      canvas.drawCircle(
        const Offset(36, 17),
        7,
        p..color = const Color(0xffffe4a0),
      );
      canvas.drawPath(
        Path()
          ..moveTo(0, 33)
          ..lineTo(15, 19)
          ..lineTo(37, 37)
          ..lineTo(54, 28)
          ..lineTo(54, 54)
          ..lineTo(0, 54)
          ..close(),
        p..color = color,
      );
      canvas.drawPath(
        Path()
          ..moveTo(0, 35)
          ..quadraticBezierTo(20, 47, 54, 25)
          ..lineTo(54, 54)
          ..lineTo(0, 54)
          ..close(),
        p..color = dark,
      );
    } else {
      canvas.translate(27, 27);
      for (int i = -1; i <= 1; i++) {
        canvas.save();
        canvas.rotate(i * .43);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-9, -19, 18, 38),
            const Radius.circular(5),
          ),
          p
            ..color = i == 0
                ? color
                : i == -1
                ? dark
                : _mix(color, Colors.white, .35),
        );
        canvas.restore();
      }
      canvas.drawCircle(const Offset(0, 12), 2.5, p..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_FinishArt old) =>
      old.color != color ||
      old.needle != needle ||
      old.scene != scene ||
      old.dial != dial;
}
