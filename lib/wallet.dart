import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'config.dart';

enum Category { theme, wallpaper, skin, tools }

enum Item {
  coral(Category.theme, 'Ember', 'Burnt orange accents', 35),
  sea(Category.theme, 'Marine', 'Deep blue accents', 35),
  rose(Category.wallpaper, 'Sunset', 'Warm vermilion background', 20),
  blue(Category.wallpaper, 'Twilight', 'Indigo background', 20),
  first(Category.skin, 'Lagoon', 'Turquoise highlights', 10),
  second(Category.skin, 'Peony', 'Pink highlights', 25),
  rare(Category.skin, 'Amber', 'Golden tile highlights', 125),
  toolA(Category.tools, 'Compass', 'Show starting letters', 25),
  toolB(Category.tools, 'Lengths', 'Show word lengths', 40),
  toolC(Category.tools, 'Haptics', 'Feel each found word', 55),
  twice(
    Category.tools,
    'Double rewards',
    'Double daily gifts and earned coins',
    150,
  );

  const Item(this.category, this.title, this.description, this.price);
  final Category category;
  final String title;
  final String description;
  final int price;
}

class Wallet extends ChangeNotifier {
  Wallet(this.box);
  final Box box;
  Future<void> _queue = Future.value();
  Map get _state => box.get('wallet', defaultValue: <String, dynamic>{}) as Map;
  int get coins => _state['coins'] ?? 0;
  bool owns(Item item) => _state['own.${item.name}'] == true;
  bool active(Item item) => owns(item) && _state['use.${item.name}'] == true;
  String get today => DateTime.now().toIso8601String().substring(0, 10);
  bool get claimed => _state['daily'] == today;

  List<Map> get groups => List<Map>.from(_state['groups'] ?? []);
  dynamic value(String key) => _state['app.$key'];
  Future<void> save(String key, dynamic v) => _write((s) {
    s['app.$key'] = v;
  });
  String? get selected => _state['selected'];
  int get earned => _state['day'] == today ? (_state['count'] ?? 0) : 0;
  Future<T> change<T>(T Function(Map state, List<Map> groups) operation) =>
      _write((state) {
        final list = List<Map>.from(state['groups'] ?? []);
        final result = operation(state, list);
        state['groups'] = list;
        return result;
      });
  void reward(Map state) {
    if (earned >= 40) return;
    state['day'] = today;
    state['count'] = earned + 1;
    state['coins'] = coins + multiplier * 2;
  }

  Future<void> select(String id) => _write((s) {
    s['selected'] = id;
  });
  Future<void> remove(String id) => change((s, list) {
    list.removeWhere((e) => e['id'] == id);
    if (selected == id) s.remove('selected');
  });
  // One persisted record for balance, entitlements and delivery identifiers.
  Future<T> _write<T>(T Function(Map data) mutate) {
    final result = _queue.then((_) async {
      final data = jsonDecode(jsonEncode(_state)) as Map;
      final value = mutate(data);
      await box.put('wallet', data);
      notifyListeners();
      return value;
    });
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  void _equip(Map data, Item item, bool use) {
    if (item.category != Category.tools) {
      for (final other in Item.values.where(
        (e) => e.category == item.category,
      )) {
        data['use.${other.name}'] = false;
      }
    }
    data['use.${item.name}'] = use;
  }

  Future<bool> apply(Item item) => _write((data) {
    if (!owns(item)) {
      if (coins < item.price) return false;
      data['coins'] = coins - item.price;
      data['own.${item.name}'] = true;
    }
    _equip(data, item, !active(item));
    return true;
  });
  Future<void> resetLook() => _write((data) {
    for (final i in Item.values.where((e) => e.category != Category.tools)) {
      data['use.${i.name}'] = false;
    }
  });
  int get multiplier => active(Item.twice) ? 2 : 1;
  Future<int> daily() => _write((data) {
    if (claimed) return 0;
    data['daily'] = today;
    final reward = 10 * multiplier;
    data['coins'] = coins + reward;
    return reward;
  });

  Future<bool> deliver(String sku, String token) => _write((data) {
    if (token.isEmpty || (!packs.containsKey(sku) && sku != rareId)) {
      throw ArgumentError('Unrecognized order');
    }
    final key = 'play.${sha256.convert(utf8.encode(token))}';
    if (data.containsKey(key)) return false;
    if (sku == rareId) {
      if (owns(Item.rare)) return false;
      data['own.${Item.rare.name}'] = true;
      _equip(data, Item.rare, true);
    } else {
      data['coins'] = coins + packs[sku]!;
    }
    data[key] = sku;
    return true;
  });
}
