import 'package:flutter/material.dart';
import 'wallet.dart';
import 'config.dart';

const gold = Color(0xffffcc60);
const ink = Color(0xff212238);
const mist = Color(0xff636379);
const pad = EdgeInsets.fromLTRB(18, 8, 18, 36);
TextStyle txt(double size, [Color? color, int weight = 850]) => TextStyle(
  fontSize: size,
  color: color ?? ink,
  fontFamily: 'Nunito',
  height: 1.21,
  fontVariations: [FontVariation('wght', weight.toDouble())],
  fontWeight: FontWeight.values[(weight ~/ 100 - 1).clamp(0, 8)],
);
const gap = SizedBox(height: 14);
const space = SizedBox(width: 10);

extension Look on Wallet {
  Color get tone => active(Item.coral)
      ? const Color(0xffa13b22)
      : active(Item.sea)
      ? const Color(0xff18558e)
      : const Color(seed);
  Color? get tint => active(Item.rose)
      ? const Color(0xffcb4e4c)
      : active(Item.blue)
      ? const Color(0xff3647d1)
      : null;
}

String uid() => DateTime.now().microsecondsSinceEpoch.toString();
Widget coin(int n) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    const Icon(
      Icons.monetization_on_rounded,
      color: Color(0xffdb8500),
      size: 21,
    ),
    const SizedBox(width: 5),
    Text('$n', style: txt(16)),
  ],
);
Widget label(String s) => Text(s, style: txt(20));
void toast(BuildContext c, String s) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(
    SnackBar(content: Text(s), duration: const Duration(seconds: 2)),
  );
Widget panel(
  Widget child, {
  Color color = Colors.white,
  EdgeInsets padding = const EdgeInsets.all(16),
}) => Container(
  padding: padding,
  decoration: BoxDecoration(
    color: color,
    border: Border.all(color: const Color(0x10000000)),
    borderRadius: BorderRadius.circular(21),
  ),
  child: Material(type: MaterialType.transparency, child: child),
);
Widget sunny(String title, VoidCallback onTap) => FilledButton(
  style: FilledButton.styleFrom(
    backgroundColor: gold,
    foregroundColor: ink,
    padding: const EdgeInsets.symmetric(horizontal: 16),
  ),
  onPressed: onTap,
  child: Text(title, style: txt(15)),
);
Widget titleRow(String s, Widget action) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 9),
  child: Row(
    children: [
      Expanded(child: label(s)),
      action,
    ],
  ),
);
Future<bool> confirm(BuildContext c, String s) => showDialog<bool>(
  context: c,
  builder: (ctx) => AlertDialog(
    title: Text(s),
    content: const Text('This will permanently remove it from this device.'),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(ctx, false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(ctx, true),
        child: const Text('Delete'),
      ),
    ],
  ),
).then((v) => v == true);
Future<T?> form<T>(
  BuildContext c,
  String title,
  Widget Function(BuildContext, StateSetter) fields,
) => showModalBottomSheet<T>(
  context: c,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (ctx) => StatefulBuilder(
    builder: (ctx, set) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        22,
        0,
        22,
        MediaQuery.viewInsetsOf(ctx).bottom +
            MediaQuery.paddingOf(ctx).bottom +
            24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [label(title), gap, fields(ctx, set)],
      ),
    ),
  ),
);
Widget input(
  String hint,
  String value,
  ValueChanged<String> change, {
  int limit = 48,
}) => TextFormField(
  initialValue: value,
  maxLength: limit,
  maxLines: limit > 70 ? 4 : 1,
  minLines: 1,
  textCapitalization: TextCapitalization.sentences,
  onChanged: change,
  decoration: InputDecoration(
    labelText: hint,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
  ),
);
Widget progress(double v, Color color) => LinearProgressIndicator(
  backgroundColor: color.withValues(alpha: .13),
  value: v,
  color: color,
  minHeight: 7,
  borderRadius: BorderRadius.circular(10),
);

Widget shopLink(Wallet w, VoidCallback go) => TextButton.icon(
  onPressed: go,
  style: TextButton.styleFrom(
    backgroundColor: const Color(0xffffe9b8),
    foregroundColor: ink,
  ),
  icon: const Icon(Icons.storefront_outlined, size: 19),
  label: Text('Shop · ${w.coins}', style: txt(13)),
);
String dayKey(DateTime d) => d.toIso8601String().substring(0, 10);
String shortDate(BuildContext c, String key) =>
    MaterialLocalizations.of(c).formatMediumDate(DateTime.parse(key));
Widget chips(
  List<String> list,
  String selected,
  ValueChanged<String> onChange,
) => Wrap(
  spacing: 6,
  children: [
    for (final s in list)
      ChoiceChip(
        label: Text(s),
        selected: s == selected,
        showCheckmark: false,
        onSelected: (_) => onChange(s),
      ),
  ],
);
