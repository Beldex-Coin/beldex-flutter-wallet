import 'dart:async';

import 'package:beldex_wallet/src/swap/exchange/models/exchange_offer.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_exchange_service.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_models.dart';
import 'package:beldex_wallet/src/swap/util/data_class.dart';
import 'package:flutter/foundation.dart';

/// Live offers for the pair and amount on screen. The home screen and both
/// sheets listen to the same instance, so they always show the same quotes.
class SwapspaceOffersController extends ChangeNotifier {
  SwapspaceOffersController({required this.from, required this.to});

  static const refreshSeconds = 25;

  SwapspaceExchangeService? service;
  Coins from;
  Coins to;
  String amount = '0.01';

  /// The full list from `/amounts`. Only loaded while the offers sheet is open.
  List<ExchangeOffer> offers = [];

  /// What the home screen and quick exchange show, per rate type.
  List<ExchangeOffer> floatQuotes = [];
  List<ExchangeOffer> fixedQuotes = [];
  bool _listOpen = false;

  List<SwapspacePartner> partners = [];
  bool loading = true;
  String? error;
  int secondsLeft = refreshSeconds;

  /// Set while the app is in the background.
  bool paused = false;

  /// Returns false while nothing that shows the offers is on screen.
  bool Function() isVisible = () => true;

  Timer? _ticker;
  Timer? _debounce;
  int _request = 0;
  bool _disposed = false;

  double get amountValue => double.tryParse(amount) ?? 0;

  Future<void> start(SwapspaceExchangeService exchange) async {
    service = exchange;
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    try {
      partners = await exchange.getPartners();
    } catch (e) {
      // Offers still work; cards fall back to the partner's id.
      print('SwapSpace partners failed: $e');
    }
    await refresh();
  }

  List<ExchangeOffer> quotes({required bool fixed}) =>
      fixed ? fixedQuotes : floatQuotes;

  /// The offers sheet was opened: load every offer and keep them fresh.
  void openList() {
    _listOpen = true;
    offers = [];
    error = null;
    refresh();
  }

  void closeList() => _listOpen = false;

  void _clear() {
    offers = [];
    floatQuotes = [];
    fixedQuotes = [];
  }

  void setPair(Coins newFrom, Coins newTo) {
    from = newFrom;
    to = newTo;
    _invalidate();
    refresh();
  }

  void setAmount(String value) {
    if (value == amount) return;
    amount = value;
    _invalidate();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), refresh);
  }

  /// Quotes for the old input must never be usable for the new one.
  void _invalidate() {
    _request++;
    _clear();
    error = null;
    loading = amountValue > 0;
    _notify();
  }

  Future<void> refresh({bool force = false}) async {
    final exchange = service;
    if (exchange == null) return;
    final request = ++_request;
    secondsLeft = refreshSeconds;
    if (amountValue <= 0) {
      _clear();
      loading = false;
      _notify();
      return;
    }
    loading = true;
    _notify();
    try {
      if (_listOpen) {
        final list = await exchange.getOffers(
          fromCurrency: from.name ?? '',
          fromNetwork: from.protocol ?? '',
          toCurrency: to.name ?? '',
          toNetwork: to.protocol ?? '',
          amount: amount,
          forceRefresh: force,
        );
        if (request != _request) return;
        offers = list;
        floatQuotes = offersOfType(list, false);
        fixedQuotes = offersOfType(list, true);
      } else {
        Future<List<ExchangeOffer>> best(bool fixed) => exchange.getBestQuotes(
          fromCurrency: from.name ?? '',
          fromNetwork: from.protocol ?? '',
          toCurrency: to.name ?? '',
          toNetwork: to.protocol ?? '',
          amount: amount,
          fixed: fixed,
          forceRefresh: force,
        );
        final results = await Future.wait([best(false), best(true)]);
        if (request != _request) return;
        offers = [];
        floatQuotes = results[0];
        fixedQuotes = results[1];
      }
      error = null;
    } catch (e) {
      if (request != _request) return;
      _clear();
      error = '$e';
    }
    loading = false;
    secondsLeft = refreshSeconds;
    _notify();
  }

  void _tick() {
    if (paused || loading || amountValue <= 0 || !isVisible()) return;
    if (secondsLeft > 1) {
      secondsLeft--;
      _notify();
    } else {
      refresh(force: true);
    }
  }

  SwapspacePartner? partnerFor(String name) {
    for (final partner in partners) {
      if (partner.matches(name)) return partner;
    }
    return null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _debounce?.cancel();
    super.dispose();
  }
}
