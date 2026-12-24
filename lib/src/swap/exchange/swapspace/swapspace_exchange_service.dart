import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:beldex_wallet/src/swap/api_keys.dart';
import 'package:beldex_wallet/src/swap/exchange/base_exchange_service.dart';
import 'package:beldex_wallet/src/swap/exchange/models/coin_info.dart';
import 'package:beldex_wallet/src/swap/exchange/models/exchange_offer.dart';
import 'package:beldex_wallet/src/swap/exchange/models/exchange_rate.dart';
import 'package:beldex_wallet/src/swap/exchange/models/order_info.dart';
import 'package:beldex_wallet/src/swap/exchange/models/order_request.dart';
import 'package:beldex_wallet/src/swap/exchange/models/pair_params.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_config.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_models.dart';
import 'package:beldex_wallet/src/swap/model/validate_address_model.dart';
import 'package:http/http.dart' as http;

class SwapspaceExchangeService extends BaseExchangeService {
  SwapspaceExchangeService({http.Client? client, SwapspaceConfig? config})
    : _client = client ?? http.Client(),
      config =
          config ??
          SwapspaceConfig.fromEnvironment(apiKey: ApiKeys.swapspaceApiKey);

  final http.Client _client;
  final SwapspaceConfig config;

  static const _timeout = Duration(seconds: 20);
  static const _ipTimeout = Duration(seconds: 10);
  static const _listTtl = Duration(minutes: 10);

  /// Shorter than the two minutes a rate id stays valid.
  static const offersTtl = Duration(seconds: 25);

  List<SwapspaceCurrency> _currencies = [];
  DateTime? _currenciesAt;
  List<SwapspacePartner> _partners = [];
  DateTime? _partnersAt;
  final Map<String, ({DateTime at, List<ExchangeOffer> offers})> _offersCache =
      {};
  final Map<String, Future<List<ExchangeOffer>>> _offersInFlight = {};
  final Map<String, ({DateTime at, List<ExchangeOffer> offers})> _bestCache =
      {};

  @override
  String get exchangeName => 'swapspace';

  @override
  String get exchangeUrl => 'https://swapspace.co';

  Map<String, String> get _headers {
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (config.baseUrl.isEmpty) {
      throw SwapspaceException(
        'SwapSpace is not configured: set SWAPSPACE_BASE_URL.',
      );
    }
    if (config.usesProxy) return headers;
    if (config.apiKey.isEmpty) {
      throw SwapspaceException(
        'SwapSpace is not configured: set SWAPSPACE_API_KEY.',
      );
    }
    headers['Authorization'] = config.apiKey;
    return headers;
  }

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${config.baseUrl}$path').replace(queryParameters: query);

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(_timeout);
    } on TimeoutException {
      throw SwapspaceException('SwapSpace did not respond in time.');
    } on SocketException {
      throw SwapspaceException('Could not reach SwapSpace.');
    } on http.ClientException {
      throw SwapspaceException('Could not reach SwapSpace.');
    }

    dynamic body;
    var isJson = true;
    try {
      body = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      isJson = false;
      body = response.body.trim();
    }
    final status = response.statusCode;
    if (status >= 200 && status < 300 && isJson) return body;
    throw SwapspaceException(_errorMessage(status, body), statusCode: status);
  }

  String _errorMessage(int status, dynamic body) {
    if (status == 429) {
      return 'Too many requests to SwapSpace. Please try again shortly.';
    }
    if (body is Map) {
      final message = body['message'] ?? body['error'];
      if (message is String && message.isNotEmpty) return message;
    }
    // Some errors come back as plain text. Markup is never shown.
    if (body is String &&
        body.isNotEmpty &&
        body.length <= 160 &&
        !body.startsWith('<')) {
      return body;
    }
    return 'SwapSpace request failed ($status).';
  }

  Future<dynamic> _get(String path, [Map<String, String>? query]) {
    final headers = _headers;
    return _send(() => _client.get(_uri(path, query), headers: headers));
  }

  bool _fresh(DateTime? at, Duration ttl) =>
      at != null && DateTime.now().difference(at) < ttl;

  Future<List<SwapspaceCurrency>> getSwapspaceCurrencies() async {
    if (_fresh(_currenciesAt, _listTtl)) return _currencies;
    final response = await _get('/currencies');
    if (response is! List) return [];
    _currencies = response
        .whereType<Map>()
        .map((e) => SwapspaceCurrency.fromJson(Map<String, dynamic>.from(e)))
        .where((c) => c.code.isNotEmpty && c.network.isNotEmpty)
        .toList();
    _currenciesAt = DateTime.now();
    return _currencies;
  }

  @override
  Future<List<CoinInfo>> getCurrencies() async {
    final currencies = await getSwapspaceCurrencies();
    return currencies
        .map(
          (c) => CoinInfo(
            name: c.code.toUpperCase(),
            ticker: c.code.toUpperCase(),
            fullName: c.name,
            enabled: c.deposit || c.withdrawal,
            // "From" is the coin the user sends, so it must accept deposits.
            enabledFrom: c.deposit,
            enabledTo: c.withdrawal,
            fixRateEnabled: true,
            extraIdName: c.hasExtraId
                ? (c.extraIdName.isEmpty ? 'Memo' : c.extraIdName)
                : null,
            logoUrl: c.icon,
            protocol: c.network,
            network: c.network,
            blockchain: c.network,
            contractAddress: c.contractAddress,
            popular: c.popular,
          ),
        )
        .toList();
  }

  Future<List<SwapspacePartner>> getPartners() async {
    if (_fresh(_partnersAt, _listTtl)) return _partners;
    final response = await _get('/partners');
    if (response is! List) return [];
    _partners = response
        .whereType<Map>()
        .map((e) => SwapspacePartner.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    _partnersAt = DateTime.now();
    return _partners;
  }

  Future<SwapspacePartner?> getPartner(String name) async {
    for (final partner in await getPartners()) {
      if (partner.matches(name)) return partner;
    }
    return null;
  }

  Map<String, String> _pairQuery(
    String fromCurrency,
    String fromNetwork,
    String toCurrency,
    String toNetwork,
    String amount,
  ) => {
    'fromCurrency': fromCurrency.toLowerCase(),
    'fromNetwork': fromNetwork.toLowerCase(),
    'toCurrency': toCurrency.toLowerCase(),
    'toNetwork': toNetwork.toLowerCase(),
    'amount': amount,
  };

  static bool _isNoOffer(SwapspaceException error) =>
      error.statusCode == 404 ||
      error.message.toLowerCase().contains('no offer');

  /// The quote for one rate type, from `/amounts/best`. When that finds no
  /// usable offer (404 "No offer found"), the offers of that type from
  /// `/amounts` are returned instead, the best one first. They also carry the
  /// limits to show when the amount is too small or too large.
  Future<List<ExchangeOffer>> getBestQuotes({
    required String fromCurrency,
    required String fromNetwork,
    required String toCurrency,
    required String toNetwork,
    required String amount,
    required bool fixed,
    bool forceRefresh = false,
  }) async {
    final query = {
      ..._pairQuery(fromCurrency, fromNetwork, toCurrency, toNetwork, amount),
      'fixed': '$fixed',
    };
    final key = query.values.join(':');
    final cached = _bestCache[key];
    if (!forceRefresh && cached != null && _fresh(cached.at, offersTtl)) {
      return cached.offers;
    }
    try {
      final response = await _get('/amounts/best', query);
      if (response is Map) {
        final offer = ExchangeOffer.fromJson(
          Map<String, dynamic>.from(response),
        );
        if (offer.available && offer.fixed == fixed) {
          _bestCache[key] = (at: DateTime.now(), offers: [offer]);
          return [offer];
        }
      }
    } on SwapspaceException catch (error) {
      if (!_isNoOffer(error)) rethrow;
    }
    final offers = await getOffers(
      fromCurrency: fromCurrency,
      fromNetwork: fromNetwork,
      toCurrency: toCurrency,
      toNetwork: toNetwork,
      amount: amount,
      forceRefresh: forceRefresh,
    );
    return offersOfType(offers, fixed);
  }

  /// All offers for the pair, sorted with [sortOffers]. An empty list means no
  /// partner can exchange it.
  @override
  Future<List<ExchangeOffer>> getOffers({
    required String fromCurrency,
    required String fromNetwork,
    required String toCurrency,
    required String toNetwork,
    required String amount,
    bool forceRefresh = false,
  }) {
    final query = _pairQuery(
      fromCurrency,
      fromNetwork,
      toCurrency,
      toNetwork,
      amount,
    );
    final key = query.values.join(':');
    final cached = _offersCache[key];
    if (!forceRefresh && cached != null && _fresh(cached.at, offersTtl)) {
      return Future.value(cached.offers);
    }
    return _offersInFlight[key] ??= _fetchOffers(query, key).whenComplete(() {
      _offersInFlight.remove(key);
    });
  }

  Future<List<ExchangeOffer>> _fetchOffers(
    Map<String, String> query,
    String key,
  ) async {
    dynamic response;
    try {
      response = await _get('/amounts', query);
    } on SwapspaceException catch (error) {
      if (!_isNoOffer(error)) rethrow;
      response = const [];
    }
    final offers = response is List
        ? sortOffers(
            response.whereType<Map>().map(
              (e) => ExchangeOffer.fromJson(Map<String, dynamic>.from(e)),
            ),
          )
        : <ExchangeOffer>[];
    _offersCache[key] = (at: DateTime.now(), offers: offers);
    return offers;
  }

  /// The rate for the offer the user picked. If that offer is gone, the best
  /// offer of the same rate type is returned; [createOrder] still refuses to
  /// switch partners, so the screen has to ask the user first.
  ///
  /// [ExchangeRate.minAmount] and [ExchangeRate.maxAmount] are only filled in
  /// when the amount breaks that limit, which is what the swap screens expect.
  Future<ExchangeRate> getRateForOffer({
    required String fromCurrency,
    required String fromNetwork,
    required String toCurrency,
    required String toNetwork,
    required String amount,
    String? partner,
    bool? fixed,
    bool quick = false,
  }) async {
    // Quick exchange always quotes the current best offer.
    final offers = quick
        ? await getBestQuotes(
            fromCurrency: fromCurrency,
            fromNetwork: fromNetwork,
            toCurrency: toCurrency,
            toNetwork: toNetwork,
            amount: amount,
            fixed: fixed ?? false,
          )
        : await getOffers(
            fromCurrency: fromCurrency,
            fromNetwork: fromNetwork,
            toCurrency: toCurrency,
            toNetwork: toNetwork,
            amount: amount,
          );
    final typed = offersOfType(offers, fixed);
    if (typed.isEmpty) {
      throw SwapspaceException('No offers are available for this pair.');
    }
    final offer =
        (partner == null || quick
            ? null
            : findOffer(typed, partner: partner, fixed: fixed ?? false)) ??
        bestOffer(typed);
    final value = double.tryParse(amount) ?? 0;
    final limits = offerLimits(typed);
    final toAmount = offer?.toAmount ?? 0;
    return ExchangeRate(
      partner: offer?.partner,
      from: fromCurrency,
      to: toCurrency,
      amountFrom: amount,
      amountTo: toAmount.toString(),
      rate: value == 0 ? '0' : (toAmount / value).toString(),
      minAmount: offer == null && value < limits.min
          ? limits.min.toString()
          : '',
      maxAmount: offer == null && limits.max > 0 && value > limits.max
          ? limits.max.toString()
          : '',
    );
  }

  @override
  Future<ExchangeRate?> getExchangeRate({
    required String fromCurrency,
    required String fromNetwork,
    required String toCurrency,
    required String toNetwork,
    required String amount,
  }) => getRateForOffer(
    fromCurrency: fromCurrency,
    fromNetwork: fromNetwork,
    toCurrency: toCurrency,
    toNetwork: toNetwork,
    amount: amount,
  );

  @override
  Future<PairParams?> getPairParams({
    required String fromCurrency,
    required String fromNetwork,
    required String toCurrency,
    required String toNetwork,
    required String amount,
  }) async {
    final offers = await getOffers(
      fromCurrency: fromCurrency,
      fromNetwork: fromNetwork,
      toCurrency: toCurrency,
      toNetwork: toNetwork,
      amount: amount,
    );
    if (offers.isEmpty) return null;
    final float = offerLimits(offersOfType(offers, false));
    final fixed = offerLimits(offersOfType(offers, true));
    return PairParams(
      fromCurrency: fromCurrency,
      toCurrency: toCurrency,
      minAmountFloat: float.min.toString(),
      maxAmountFloat: float.max.toString(),
      minAmountFixed: fixed.min.toString(),
      maxAmountFixed: fixed.max.toString(),
    );
  }

  @override
  Future<ValidateAddressResult?> validateAddress({
    required String currency,
    required String network,
    required String address,
    String? memo,
  }) async {
    for (final coin in await getSwapspaceCurrencies()) {
      if (coin.matches(currency, network)) {
        return ValidateAddressResult(result: coin.acceptsAddress(address));
      }
    }
    return ValidateAddressResult(result: false);
  }

  /// Creates an exchange with exactly the partner and rate type the user
  /// picked.
  @override
  Future<OrderInfo?> createOrder(OrderRequest request) async {
    final partner = request.partner;
    final fixed = request.fixed;
    if (partner == null || fixed == null) {
      throw SwapspaceException('Choose an offer first.');
    }
    // Looked up before quoting, so the rate id is as fresh as possible.
    final userIp = config.usesProxy ? null : await _userIp();
    final offers = request.quick
        ? await getBestQuotes(
            fromCurrency: request.fromCurrency,
            fromNetwork: request.fromNetwork,
            toCurrency: request.toCurrency,
            toNetwork: request.toNetwork,
            amount: request.depositAmount,
            fixed: fixed,
          )
        : await getOffers(
            fromCurrency: request.fromCurrency,
            fromNetwork: request.fromNetwork,
            toCurrency: request.toCurrency,
            toNetwork: request.toNetwork,
            amount: request.depositAmount,
          );
    final offer = findOffer(offers, partner: partner, fixed: fixed);
    if (offer == null) {
      throw SwapspaceException(
        'This offer is no longer available. Please choose another one.',
      );
    }
    final body = <String, dynamic>{
      'partner': offer.partner,
      'fromCurrency': request.fromCurrency.toLowerCase(),
      'fromNetwork': request.fromNetwork.toLowerCase(),
      'toCurrency': request.toCurrency.toLowerCase(),
      'toNetwork': request.toNetwork.toLowerCase(),
      'amount': num.tryParse(request.depositAmount) ?? request.depositAmount,
      'direction': offer.direction,
      'fixed': offer.fixed,
      'address': request.destinationAddress.trim(),
      'extraId': request.destinationAddressMemo ?? '',
      'rateId': offer.id,
      'refund': request.refundAddress?.trim() ?? '',
      'refundExtraId': request.refundAddressMemo ?? '',
      // The proxy fills this in from the request it receives.
      if (userIp != null) 'userIp': userIp,
      'userAgent': 'BeldexWallet (${Platform.operatingSystem})',
      'userTimezone': _timezone(),
      'userAcceptLanguage': _acceptLanguage(),
    };
    final headers = _headers;
    final response = await _send(
      () => _client.post(
        _uri('/exchange'),
        headers: headers,
        body: jsonEncode(body),
      ),
    );
    // The rate id is spent, so never reuse the cached offers.
    _offersCache.clear();
    _bestCache.clear();
    if (response is! Map) {
      throw SwapspaceException('SwapSpace returned an unexpected answer.');
    }
    return mapOrder(Map<String, dynamic>.from(response));
  }

  /// The user's public IP address, which SwapSpace requires for an exchange.
  /// Asked for every time because it changes with the network. No SwapSpace
  /// headers are sent to the lookup service.
  Future<String> _userIp() async {
    try {
      final response = await _client
          .get(Uri.parse(SwapspaceConfig.ipLookupUrl))
          .timeout(_ipTimeout);
      final ip = response.body.trim();
      if (response.statusCode == 200 && InternetAddress.tryParse(ip) != null) {
        return ip;
      }
      print('IP lookup failed (${response.statusCode})');
    } catch (error) {
      print('IP lookup failed: $error');
    }
    throw SwapspaceException(
      'Could not find your IP address. Check your connection and try again.',
    );
  }

  static String _timezone() {
    final offset = DateTime.now().timeZoneOffset;
    final minutes = offset.inMinutes.abs();
    String two(int value) => value.toString().padLeft(2, '0');
    return 'GMT${offset.isNegative ? '-' : '+'}'
        '${two(minutes ~/ 60)}:${two(minutes % 60)}';
  }

  static String _acceptLanguage() {
    final tag = Platform.localeName.split('.').first.replaceAll('_', '-');
    if (tag.length < 2 || tag == 'C') return 'en-US,en';
    return '$tag,${tag.split('-').first}';
  }

  static OrderInfoExtended mapOrder(Map<String, dynamic> json) {
    Map<String, dynamic> map(dynamic value) =>
        value is Map ? Map<String, dynamic>.from(value) : {};
    String? text(dynamic value) =>
        value == null || '$value'.isEmpty ? null : '$value';

    final id = text(json['id']);
    if (id == null) {
      throw SwapspaceException('SwapSpace returned an order without an id.');
    }
    final from = map(json['from']);
    final to = map(json['to']);
    final timestamps = map(json['timestamps']);
    final explorer = map(json['blockExplorerTransactionUrl']);
    return OrderInfoExtended(
      orderId: id,
      type: json['fixed'] == true ? 'fixed' : 'float',
      payinAddress: text(from['address']),
      payinExtraId: text(from['extraId']),
      payoutAddress: text(to['address']),
      payoutExtraId: text(to['extraId']),
      refundAddress: text(json['refundAddress'] ?? from['refundAddress']),
      refundExtraId: text(json['refundExtraId'] ?? from['refundExtraId']),
      amountExpectedFrom: text(from['amount']),
      amountExpectedTo: text(to['amount']),
      amountTo: text(to['amount']),
      status: (text(json['status']) ?? 'waiting').toLowerCase(),
      currencyFrom: text(from['code'])?.toLowerCase(),
      currencyTo: text(to['code'])?.toLowerCase(),
      payTill: parseSwapspaceTime(timestamps['expiresAt'])?.toIso8601String(),
      createdAt: parseSwapspaceTime(
        timestamps['createdAt'],
      )?.millisecondsSinceEpoch,
      payinConfirmations: json['confirmations'] is num &&
              (json['confirmations'] as num) > 0
          ? json['confirmations']
          : 0,
      rawResponse: json,
      rate: text(json['rate']),
      payinHash: text(from['transactionHash']),
      payoutHash: text(to['transactionHash']),
      payoutHashLink: text(explorer['to']),
    );
  }

  @override
  Future<OrderInfoExtended?> getOrderInfo(
    String orderId,
    String? destinationAddress,
  ) async {
    final response = await _get('/exchange/${Uri.encodeComponent(orderId)}');
    if (response is! Map) return null;
    return mapOrder(Map<String, dynamic>.from(response));
  }
}
