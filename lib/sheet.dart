import 'shop_ui.dart';
import 'package:flutter/material.dart';
import 'config.dart';
import 'wallet.dart';
import 'play.dart';

class PurchaseSheet extends StatefulWidget {
  const PurchaseSheet(this.wallet, this.play, {super.key});
  final Wallet wallet;
  final Play play;
  @override
  State<PurchaseSheet> createState() => _PurchaseSheetState();
}

class _PurchaseSheetState extends State<PurchaseSheet> {
  @override
  void initState() {
    super.initState();
    widget.play.addListener(_check);
    widget.wallet.addListener(_check);
  }

  void _check() {
    if (!mounted || widget.play.canBuy) return;
    final route = ModalRoute.of(context);
    if (route != null && route.isCurrent) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    widget.play.removeListener(_check);
    widget.wallet.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final play = widget.play;
    final wallet = widget.wallet;
    return ListenableBuilder(
      listenable: Listenable.merge([play, wallet]),
      builder: (context, _) {
        if (!play.canBuy) return const SizedBox.shrink();
        return PackCatalog(wallet, play, Item.rare, rareId);
      },
    );
  }
}
