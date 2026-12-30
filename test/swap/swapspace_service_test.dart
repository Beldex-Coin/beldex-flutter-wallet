import 'dart:convert';

import 'package:beldex_wallet/src/swap/exchange/models/exchange_offer.dart';
import 'package:beldex_wallet/src/swap/exchange/models/order_request.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_config.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_exchange_service.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const config = SwapspaceConfig(baseUrl: 'https://proxy.test/api/v2');

const offers = [
  {
    'id': 'rate-1',
    'partner': 'exolix',
    'fixed': false,
    'exists': true,
    'fromAmount': 1,
    'toAmount': 20,
    'min': 0.1,
    'max': 0,
  },
];

const order = {
  'id': 'abc123',
  'fixed': false,
  'status': 'waiting',
  'confirmations': -1,
  'timestamps': {
    'createdAt': '2022-04-26T12:33:56',
    'expiresAt': '2022-04-26T15:33:56',
  },
  'from': {'code': 'btc', 'amount': 1, 'address': 'deposit', 'extraId': ''},
  'to': {'code': 'bdx', 'amount': 20, 'address': 'payout'},
};

OrderRequest request(String partner) => OrderRequest(
  fromCurrency: 'btc',
  fromNetwork: 'btc',
  toCurrency: 'bdx',
  toNetwork: 'bdx',
  destinationAddress: 'payout',
  depositAmount: '1',
  partner: partner,
  fixed: false,
);

SwapspaceExchangeService service(
  Future<http.Response> Function(http.Request) handler,
) => SwapspaceExchangeService(client: MockClient(handler), config: config);

http.Response json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

void main() {
  test('creates an order with the chosen offer and its rate id', () async {
    Map<String, dynamic>? sent;
    final swap = service((r) async {
      expect(r.headers.containsKey('Authorization'), isFalse);
      if (r.method == 'GET') return json(offers);
      sent = jsonDecode(r.body) as Map<String, dynamic>;
      return json(order, 201);
    });
    final result = await swap.createOrder(request('exolix'));
    expect(sent!['rateId'], 'rate-1');
    expect(sent!['partner'], 'exolix');
    expect(sent!.containsKey('userIp'), isFalse);
    expect(result!.orderId, 'abc123');
    expect(result.payinAddress, 'deposit');
    expect(result.payinConfirmations, 0);
    expect(result.payTill, '2022-04-26T15:33:56.000Z');
  });

  test('never switches to another partner', () async {
    var posted = false;
    final swap = service((r) async {
      if (r.method == 'POST') posted = true;
      return json(offers);
    });
    await expectLater(
      swap.createOrder(request('changenow')),
      throwsA(isA<SwapspaceException>()),
    );
    expect(posted, isFalse);
  });

  test('turns a non-JSON error into a readable message', () async {
    final swap = service(
      (r) async => http.Response('<html>Bad gateway</html>', 502),
    );
    await expectLater(
      swap.getCurrencies(),
      throwsA(
        isA<SwapspaceException>().having(
          (e) => e.message,
          'message',
          'SwapSpace request failed (502).',
        ),
      ),
    );
  });

  test('fills limits only when the amount breaks them', () async {
    final swap = service((r) async => json(offers));
    final rate = await swap.getRateForOffer(
      fromCurrency: 'btc',
      fromNetwork: 'btc',
      toCurrency: 'bdx',
      toNetwork: 'bdx',
      amount: '1',
    );
    expect(rate.minAmount, '');
    expect(rate.maxAmount, '');
    expect(rate.amountTo, '20.0');
  });

  Future<List<ExchangeOffer>> quotes(SwapspaceExchangeService swap) =>
      swap.getBestQuotes(
        fromCurrency: 'btc',
        fromNetwork: 'btc',
        toCurrency: 'bdx',
        toNetwork: 'bdx',
        amount: '1',
        fixed: false,
      );

  test('quotes from /amounts/best without loading the list', () async {
    final paths = <String>[];
    final swap = service((r) async {
      paths.add(r.url.path);
      return json(offers.first);
    });
    final result = await quotes(swap);
    expect(result.single.partner, 'exolix');
    expect(paths, ['/api/v2/amounts/best']);
  });

  test('falls back to /amounts when no best offer is found', () async {
    final paths = <String>[];
    final swap = service((r) async {
      paths.add(r.url.path);
      if (r.url.path.endsWith('/best')) {
        return http.Response('No offer found', 404);
      }
      return json(offers);
    });
    final result = await quotes(swap);
    expect(result.first.partner, 'exolix');
    expect(paths, ['/api/v2/amounts/best', '/api/v2/amounts']);
  });

  test('quick exchange uses /amounts/best up to the order', () async {
    final paths = <String>[];
    final swap = service((r) async {
      paths.add(r.url.path);
      if (r.method == 'POST') return json(order, 201);
      return json(offers.first);
    });
    final rate = await swap.getRateForOffer(
      fromCurrency: 'btc',
      fromNetwork: 'btc',
      toCurrency: 'bdx',
      toNetwork: 'bdx',
      amount: '1',
      partner: 'exolix',
      fixed: false,
      quick: true,
    );
    expect(rate.partner, 'exolix');
    await swap.createOrder(
      OrderRequest(
        fromCurrency: 'btc',
        fromNetwork: 'btc',
        toCurrency: 'bdx',
        toNetwork: 'bdx',
        destinationAddress: 'payout',
        depositAmount: '1',
        partner: 'exolix',
        fixed: false,
        quick: true,
      ),
    );
    expect(paths, ['/api/v2/amounts/best', '/api/v2/exchange']);
  });
}
