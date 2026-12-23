class ExchangeRate {
  ExchangeRate({
    required this.from,
    required this.to,
    required this.amountFrom,
    required this.amountTo,
    required this.rate,
    this.networkFee,
    this.minAmount = '0',
    this.maxAmount = '0',
    this.platformFee,
    this.partner
  });

  final String from;
  final String to;
  final String amountFrom;
  final String amountTo;
  final String rate;
  final String? networkFee;
  final String minAmount;
  final String maxAmount;
  final String? platformFee;
  /// The partner behind this quote, for exchanges that compare several.
  final String? partner;
}
