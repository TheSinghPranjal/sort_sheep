import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/json_store.dart';
import 'power_up.dart';

class Wallet {
  const Wallet({required this.coins, required this.powerUps});

  final int coins;
  final Map<PowerUp, int> powerUps;

  int count(PowerUp p) => powerUps[p] ?? 0;
  bool canUse(PowerUp p) => p.isUnlimited || count(p) > 0 || coins >= p.price;
}

final powerUpManagerProvider = NotifierProvider<PowerUpManager, Wallet>(
  PowerUpManager.new,
);

/// Coins and power-up stock.
class PowerUpManager extends Notifier<Wallet> {
  static const _key = 'wallet';

  @override
  Wallet build() =>
      ref
          .read(jsonStoreProvider)
          .read(
            _key,
            (j) => Wallet(
              coins: j['coins'] as int,
              powerUps: {
                for (final p in PowerUp.values)
                  p: (j['powerUps'] as Map)[p.name] as int? ?? p.startCount,
              },
            ),
          ) ??
      Wallet(
        coins: 0,
        powerUps: {for (final p in PowerUp.values) p: p.startCount},
      );

  /// Uses one from stock, or buys one with coins. False if neither is possible.
  bool consume(PowerUp p) {
    if (p.isUnlimited) return true;
    if (state.count(p) > 0) {
      _set(state.coins, {...state.powerUps, p: state.count(p) - 1});
      return true;
    }
    return spend(p.price);
  }

  void grant(PowerUp p) =>
      _set(state.coins, {...state.powerUps, p: state.count(p) + 1});

  void earn(int coins) => _set(state.coins + coins, state.powerUps);

  bool spend(int coins) {
    if (state.coins < coins) return false;
    _set(state.coins - coins, state.powerUps);
    return true;
  }

  void _set(int coins, Map<PowerUp, int> powerUps) {
    state = Wallet(coins: coins, powerUps: powerUps);
    ref.read(jsonStoreProvider).write(_key, {
      'coins': coins,
      'powerUps': {for (final e in powerUps.entries) e.key.name: e.value},
    });
  }
}
