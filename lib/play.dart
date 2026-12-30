import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'config.dart';
import 'wallet.dart';

enum Access { ready, disabled, offline, invalid, timeout }

Future<Access> readFlag(
  String url, {
  http.Client? client,
  Duration timeout = const Duration(seconds: 6),
}) async {
  if (url.isEmpty) return Access.disabled;
  final request = client ?? http.Client();
  try {
    final response = await request
        .get(Uri.parse(url), headers: {'Cache-Control': 'no-cache'})
        .timeout(timeout);
    if (response.statusCode != 200) return Access.offline;
    final json = jsonDecode(response.body);
    if (json is! Map) return Access.invalid;
    if (json["id"] != null && json["id"] != "" && json["id"] != packageName) {
      return Access.invalid;
    }
    final flag = json['disable'];
    if (flag == 1 || flag == '1' || flag == true) return Access.disabled;
    if (flag != 0 && flag != '0' && flag != false) return Access.invalid;
    // App identity and product IDs come from the installed app.
    return Access.ready;
  } on TimeoutException {
    return Access.timeout;
  } on FormatException {
    return Access.invalid;
  } catch (_) {
    return Access.offline;
  } finally {
    if (client == null) request.close();
  }
}

class Play extends ChangeNotifier with WidgetsBindingObserver {
  Play(this.wallet);
  final Wallet wallet;
  InAppPurchase get _store => InAppPurchase.instance;
  InAppPurchaseAndroidPlatformAddition get _android =>
      _store.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
  StreamSubscription<List<PurchaseDetails>>? _listener;
  Future<void> _delivery = Future.value();
  int _generation = 0;
  bool busy = false;
  bool refreshing = false;
  Access access = Access.disabled;
  Map<String, ProductDetails> catalog = {};
  bool get enabled => access == Access.ready;
  bool get canBuy =>
      enabled &&
      (packs.keys.any(catalog.containsKey) ||
          (catalog.containsKey(rareId) && !wallet.owns(Item.rare)));
  final notice = ValueNotifier<String?>(null);
  void start() {
    if (!Platform.isAndroid || configUrl.isEmpty) return;
    WidgetsBinding.instance.addObserver(this);
    _listener = _store.purchaseStream.listen(
      _enqueue,
      onError: (Object _) => _message('Unable to check purchases.'),
    );
    refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  void _message(String text) {
    busy = false;
    notice.value = text;
    notifyListeners();
  }

  void publishAccess(Access flag) {
    access = flag;
    if (!enabled) catalog = {};
    notifyListeners();
  }

  Future<void> refresh() async {
    if (!Platform.isAndroid || configUrl.isEmpty) return;
    final version = ++_generation;
    refreshing = true;
    notifyListeners();
    final flag = await readFlag(configUrl);
    if (version != _generation) return;
    publishAccess(flag);
    try {
      if (!await _store.isAvailable().timeout(const Duration(seconds: 8))) {
        throw StateError('Play unavailable');
      }
      // Already-paid orders still need delivery when new purchases are hidden.
      await restore(silent: true);
      if (version != _generation || !enabled) return;
      final ids = {...packs.keys, rareId};
      final response = await _store
          .queryProductDetails(ids)
          .timeout(const Duration(seconds: 10));
      if (version == _generation) {
        catalog = {
          for (final p in response.productDetails)
            if (ids.contains(p.id)) p.id: p,
        };
      }
    } catch (_) {
      if (version == _generation) catalog = {};
    } finally {
      if (version == _generation) {
        refreshing = false;
        notifyListeners();
      }
    }
  }

  Future<void> restore({bool silent = false}) async {
    if (!silent && !enabled) return;
    try {
      final past = await _android.queryPastPurchases().timeout(
        const Duration(seconds: 8),
      );
      if (past.error != null) throw StateError('Play unavailable');
      await _enqueue(past.pastPurchases);
      if (!silent) notice.value = 'Finished checking Google Play orders.';
    } catch (_) {
      if (!silent) notice.value = 'Unable to restore. Try again later.';
    }
  }

  Future<void> buy(String sku) async {
    final p = catalog[sku];
    if (!enabled ||
        p == null ||
        busy ||
        refreshing ||
        (sku == rareId && wallet.owns(Item.rare))) {
      return;
    }
    busy = true;
    notifyListeners();
    try {
      final version = _generation;
      final flag = await readFlag(configUrl);
      if (version != _generation || flag != Access.ready || !enabled) {
        if (version == _generation) {
          access = flag;
          catalog = {};
        }
        _message('Purchases unavailable. You can still spend coins.');
        return;
      }
      final param = PurchaseParam(productDetails: p);
      final started = sku == rareId
          ? await _store.buyNonConsumable(purchaseParam: param)
          : await _store.buyConsumable(
              purchaseParam: param,
              autoConsume: false,
            );
      if (!started) _message('Could not open Google Play.');
    } catch (_) {
      _message('Could not open Google Play.');
    }
  }

  Future<void> _enqueue(List<PurchaseDetails> batch) {
    _delivery = _delivery.then((_) async {
      for (final order in batch) {
        try {
          if (!packs.containsKey(order.productID) &&
              order.productID != rareId) {
            if (busy) _message('Purchase not completed.');
            continue;
          }
          if (order.status == PurchaseStatus.pending) {
            _message('Payment pending.');
            continue;
          }
          if (order.status == PurchaseStatus.canceled) {
            _message('Purchase canceled.');
            continue;
          }
          if (order.status == PurchaseStatus.error) {
            _message('Payment failed.');
            continue;
          }
          if (order is! GooglePlayPurchaseDetails) continue;
          final receipt = order.billingClientPurchase;
          if (receipt.packageName != packageName ||
              receipt.purchaseState != PurchaseStateWrapper.purchased ||
              receipt.signature.isEmpty ||
              !receipt.products.contains(order.productID) ||
              receipt.purchaseToken.isEmpty) {
            throw StateError('Invalid receipt');
          }
          // Local Play checks only. Add server verification here for a connected wallet.
          final granted = await wallet.deliver(
            order.productID,
            receipt.purchaseToken,
          );
          if (packs.containsKey(order.productID)) {
            final result = await _android.consumePurchase(order);
            if (result.responseCode != BillingResponse.ok &&
                result.responseCode != BillingResponse.itemNotOwned) {
              throw StateError('Consumption pending');
            }
          } else if (order.pendingCompletePurchase) {
            await _store.completePurchase(order);
          }
          if (granted && order.productID == rareId) {
            _message('Amber unlocked.');
          } else if (busy) {
            busy = false;
            notifyListeners();
          }
        } catch (_) {
          _message('Order needs another check. Use Restore purchases.');
        }
      }
    });
    return _delivery;
  }

  @override
  void dispose() {
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    _listener?.cancel();
    notice.dispose();
    super.dispose();
  }
}
