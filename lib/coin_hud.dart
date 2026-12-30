import 'dart:async';
import 'package:flutter/material.dart';
import 'wallet.dart';

class CoinButton extends StatelessWidget {
  const CoinButton(
    this.wallet,
    this.openShop, {
    this.showGift = false,
    super.key,
  });
  final Wallet wallet;
  final VoidCallback openShop;
  final bool showGift;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: wallet,
    builder: (_, _) => Tooltip(
      message: 'Shop',
      excludeFromSemantics: true,
      child: Semantics(
        label: 'Shop, ${wallet.coins} coins',
        button: true,
        onTap: openShop,
        excludeSemantics: true,
        child: TextButton(
          key: const Key('coin-shop'),
          onPressed: openShop,
          style: TextButton.styleFrom(
            backgroundColor: const Color(0xffffefc4),
            foregroundColor: const Color(0xff543408),
            padding: const EdgeInsets.symmetric(horizontal: 9),
            minimumSize: const Size(48, 34),
            maximumSize: const Size(104, 40),
            tapTargetSize: MaterialTapTargetSize.padded,
            shape: const StadiumBorder(
              side: BorderSide(color: Color(0xffefca72)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.monetization_on_rounded,
                color: Color(0xffb96b00),
                size: 19,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${wallet.coins}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              if (showGift) ...[
                const SizedBox(width: 4),
                const Icon(Icons.card_giftcard_rounded, size: 16),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

// Observe the persisted balance so claims, tasks and purchases share one notice.
// Keep the notice above the navigator, including open sheets and dialogs.
class CoinFeedback extends StatefulWidget {
  const CoinFeedback(
    this.wallet,
    this.child, {
    this.initialGain = 0,
    super.key,
  });
  final Wallet wallet;
  final Widget child;
  final int initialGain;

  @override
  State<CoinFeedback> createState() => _CoinFeedbackState();
}

class _CoinFeedbackState extends State<CoinFeedback> {
  late int previous;
  int gain = 0;
  Timer? hide;

  @override
  void initState() {
    super.initState();
    attach();
  }

  void attach() {
    previous = widget.wallet.coins;
    widget.wallet.addListener(changed);
    gain = widget.initialGain;
    if (gain > 0) scheduleHide();
  }

  @override
  void didUpdateWidget(CoinFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.wallet != oldWidget.wallet) {
      oldWidget.wallet.removeListener(changed);
      hide?.cancel();
      attach();
    }
  }

  void changed() {
    final balance = widget.wallet.coins;
    final delta = balance - previous;
    previous = balance;
    if (delta <= 0) return;
    setState(() => gain += delta);
    scheduleHide();
  }

  void scheduleHide() {
    hide?.cancel();
    hide = Timer(const Duration(seconds: 2), () => setState(() => gain = 0));
  }

  @override
  void dispose() {
    widget.wallet.removeListener(changed);
    hide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      if (gain > 0)
        Positioned(
          top: MediaQuery.paddingOf(context).top + 54,
          right: 14,
          child: IgnorePointer(
            child: Material(
              color: const Color(0xff193f34),
              elevation: 5,
              borderRadius: BorderRadius.circular(25),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.monetization_on_rounded,
                        color: Color(0xffffd362),
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '+$gain ${gain == 1 ? "coin" : "coins"}',
                        key: const Key('coin-gain'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
