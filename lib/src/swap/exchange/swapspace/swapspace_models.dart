import 'package:beldex_wallet/src/swap/exchange/models/exchange_offer.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_config.dart';

/// An error with a message that can be shown to the user as it is.
class SwapspaceException implements Exception {
  SwapspaceException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Turns a relative SwapSpace media path into a full URL.
String? swapspaceMediaUrl(dynamic path) {
  final value = '${path ?? ''}'.trim();
  if (value.isEmpty) return null;
  if (value.startsWith('http')) return value;
  return '${SwapspaceConfig.mediaBaseUrl}${value.startsWith('/') ? '' : '/'}$value';
}

/// Converts the API's `/pattern/flags` notation into a [RegExp].
RegExp? parseValidationRegexp(String? source) {
  var pattern = source?.trim() ?? '';
  if (pattern.isEmpty) return null;
  var caseSensitive = true;
  final end = pattern.lastIndexOf('/');
  if (pattern.startsWith('/') && end > 0) {
    caseSensitive = !pattern.substring(end + 1).contains('i');
    pattern = pattern.substring(1, end);
  }
  try {
    return RegExp(pattern, caseSensitive: caseSensitive);
  } on FormatException {
    return null;
  }
}

/// SwapSpace timestamps carry no time zone; they are read as UTC.
DateTime? parseSwapspaceTime(dynamic value) {
  final text = '${value ?? ''}'.trim();
  if (text.isEmpty) return null;
  final hasZone = RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(text);
  return DateTime.tryParse(hasZone ? text : '${text}Z')?.toUtc();
}

class SwapspaceCurrency {
  SwapspaceCurrency({
    required this.code,
    required this.network,
    required this.name,
    this.icon,
    this.deposit = false,
    this.withdrawal = false,
    this.hasExtraId = false,
    this.extraIdName = '',
    this.validationRegexp,
    this.contractAddress,
    this.popular = false,
  });

  factory SwapspaceCurrency.fromJson(Map<String, dynamic> json) =>
      SwapspaceCurrency(
        code: '${json['code'] ?? ''}',
        network: '${json['network'] ?? ''}',
        name: '${json['name'] ?? json['code'] ?? ''}',
        icon: swapspaceMediaUrl(json['icon']),
        deposit: json['deposit'] == true,
        withdrawal: json['withdrawal'] == true,
        hasExtraId: json['hasExtraId'] == true,
        extraIdName: '${json['extraIdName'] ?? ''}',
        validationRegexp: json['validationRegexp']?.toString(),
        contractAddress: json['contractAddress']?.toString(),
        popular: json['popular'] == true,
      );

  final String code;
  final String network;
  final String name;
  final String? icon;

  /// The coin can be sent to the exchange.
  final bool deposit;

  /// The coin can be received from the exchange.
  final bool withdrawal;
  final bool hasExtraId;
  final String extraIdName;
  final String? validationRegexp;
  final String? contractAddress;
  final bool popular;

  bool matches(String currency, String onNetwork) =>
      code.toLowerCase() == currency.toLowerCase() &&
      network.toLowerCase() == onNetwork.toLowerCase();

  /// Coins without a usable pattern only need a non-empty address; the
  /// exchange still rejects a wrong one when the order is created.
  bool acceptsAddress(String address) {
    final value = address.trim();
    if (value.isEmpty) return false;
    return parseValidationRegexp(validationRegexp)?.hasMatch(value) ?? true;
  }
}

class SwapspacePartner {
  SwapspacePartner({
    required this.name,
    this.path = '',
    this.icon,
    this.kycLevel = '',
    this.reqFixedRefund = false,
    this.reqFloatRefund = false,
  });

  factory SwapspacePartner.fromJson(Map<String, dynamic> json) {
    final image = json['image'] is Map ? json['image'] as Map : const {};
    return SwapspacePartner(
      name: '${json['name'] ?? ''}',
      path: '${json['path'] ?? ''}',
      icon: swapspaceMediaUrl(json['icon'] ?? image['default']),
      kycLevel: '${json['kycLevel'] ?? ''}',
      reqFixedRefund: json['reqFixedRefund'] == true,
      reqFloatRefund: json['reqFloatRefund'] == true,
    );
  }

  final String name;
  final String path;
  final String? icon;
  final String kycLevel;
  final bool reqFixedRefund;
  final bool reqFloatRefund;

  bool matches(String partner) =>
      name.toLowerCase() == partner.toLowerCase() ||
      path.toLowerCase() == partner.toLowerCase();

  bool requiresRefund({required bool fixed}) =>
      fixed ? reqFixedRefund : reqFloatRefund;
}

/// Drops partners without an offer. Offers that can be used come first, best
/// rate first; offers outside their limits follow.
List<ExchangeOffer> sortOffers(Iterable<ExchangeOffer> offers) {
  final list = offers.where((offer) => offer.exists).toList();
  list.sort((a, b) {
    if (a.available != b.available) return a.available ? -1 : 1;
    return b.toAmount.compareTo(a.toAmount);
  });
  return list;
}

/// [fixed] null means both rate types.
List<ExchangeOffer> offersOfType(List<ExchangeOffer> offers, bool? fixed) =>
    fixed == null
        ? offers
        : offers.where((offer) => offer.fixed == fixed).toList();

/// The usable offer that pays out the most, or null.
ExchangeOffer? bestOffer(List<ExchangeOffer> offers, {bool? fixed}) {
  ExchangeOffer? best;
  for (final offer in offersOfType(offers, fixed)) {
    if (!offer.available) continue;
    if (best == null || offer.toAmount > best.toAmount) best = offer;
  }
  return best;
}

ExchangeOffer? findOffer(
  List<ExchangeOffer> offers, {
  required String partner,
  required bool fixed,
}) {
  for (final offer in offers) {
    if (offer.partner == partner && offer.fixed == fixed && offer.available) {
      return offer;
    }
  }
  return null;
}

/// Upper bound in minutes of a duration such as "3" or "17-36".
int? durationMinutes(String duration) =>
    int.tryParse(duration.split('-').last.trim());

ExchangeOffer? fastestOffer(List<ExchangeOffer> offers) {
  ExchangeOffer? fastest;
  int? minutes;
  for (final offer in offers) {
    final value = durationMinutes(offer.duration);
    if (!offer.available || value == null) continue;
    if (minutes == null || value < minutes) {
      fastest = offer;
      minutes = value;
    }
  }
  return fastest;
}

/// Smallest minimum and largest maximum among [offers]. 0 means no limit.
({double min, double max}) offerLimits(List<ExchangeOffer> offers) {
  if (offers.isEmpty) return (min: 0, max: 0);
  var min = offers.first.min;
  var max = offers.first.max;
  for (final offer in offers) {
    if (offer.min < min) min = offer.min;
    if (max > 0 && (offer.max <= 0 || offer.max > max)) max = offer.max;
  }
  return (min: min, max: max);
}

/// Whether a new quote is different enough from the one on screen that the
/// user has to agree again. Floating rates get 1% room, fixed rates 0.1%.
bool quoteNeedsConfirmation({
  required double shownAmount,
  required ExchangeOffer offer,
}) {
  if (shownAmount <= 0) return true;
  final tolerance = offer.fixed ? 0.001 : 0.01;
  return offer.toAmount < shownAmount * (1 - tolerance);
}
