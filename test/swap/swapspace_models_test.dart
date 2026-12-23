import 'package:beldex_wallet/src/swap/exchange/models/exchange_offer.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_models.dart';
import 'package:flutter_test/flutter_test.dart';

ExchangeOffer offer(
  String partner,
  double toAmount, {
  bool fixed = false,
  bool exists = true,
  double from = 1,
  double min = 0,
  double max = 0,
  String duration = '10',
}) => ExchangeOffer.fromJson({
  'partner': partner,
  'fromAmount': from,
  'toAmount': toAmount,
  'fixed': fixed,
  'exists': exists,
  'min': min,
  'max': max,
  'duration': duration,
});

void main() {
  test('reads the /pattern/ notation of validationRegexp', () {
    final coin = SwapspaceCurrency.fromJson({
      'code': 'usdt',
      'network': 'eth',
      'validationRegexp': '/^(0x)[0-9A-Fa-f]{40}\$/',
    });
    expect(coin.acceptsAddress('0x${'a' * 40}'), isTrue);
    expect(coin.acceptsAddress('0x123'), isFalse);
    expect(coin.acceptsAddress(''), isFalse);
  });

  test('accepts any non-empty address without a pattern', () {
    final coin = SwapspaceCurrency.fromJson({'code': 'x', 'network': 'x'});
    expect(coin.acceptsAddress('abc'), isTrue);
  });

  test('reads timestamps without a zone as UTC', () {
    expect(
      parseSwapspaceTime('2022-04-26T12:33:56'),
      DateTime.utc(2022, 4, 26, 12, 33, 56),
    );
    expect(parseSwapspaceTime(null), isNull);
  });

  test('prefixes media paths', () {
    expect(
      swapspaceMediaUrl('/images/a.svg'),
      'https://storage.swapspace.co/images/a.svg',
    );
    expect(swapspaceMediaUrl(''), isNull);
  });

  test('sorts usable offers first and drops missing ones', () {
    final offers = sortOffers([
      offer('low', 5),
      offer('over', 50, max: 0.5),
      offer('gone', 100, exists: false),
      offer('high', 9),
    ]);
    expect(offers.map((o) => o.partner), ['high', 'low', 'over']);
    expect(bestOffer(offers)!.partner, 'high');
    expect(bestOffer(offers, fixed: true), isNull);
    expect(findOffer(offers, partner: 'over', fixed: false), isNull);
  });

  test('limits treat 0 as no limit', () {
    final limits = offerLimits([
      offer('a', 1, min: 0.2, max: 5),
      offer('b', 1, min: 0.1),
    ]);
    expect(limits.min, 0.1);
    expect(limits.max, 0);
  });

  test('picks the fastest offer by the upper bound', () {
    final fastest = fastestOffer([
      offer('slow', 2, duration: '17-36'),
      offer('fast', 1, duration: '3'),
    ]);
    expect(fastest!.partner, 'fast');
  });

  test('asks again only when the quote got clearly worse', () {
    expect(
      quoteNeedsConfirmation(shownAmount: 100, offer: offer('a', 99.5)),
      isFalse,
    );
    expect(
      quoteNeedsConfirmation(shownAmount: 100, offer: offer('a', 98)),
      isTrue,
    );
    expect(
      quoteNeedsConfirmation(
        shownAmount: 100,
        offer: offer('a', 99.5, fixed: true),
      ),
      isTrue,
    );
  });
}
