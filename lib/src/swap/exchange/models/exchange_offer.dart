class ExchangeOffer {
  ExchangeOffer({
    required this.partner,
    required this.fromAmount,
    required this.toAmount,
    required this.fixed,
    required this.min,
    required this.max,
    required this.duration,
    required this.supportRate,
    required this.direction,
    required this.routingType,
    this.id = '',
    this.exists = true,
  });

  factory ExchangeOffer.fromJson(Map<String, dynamic> json) {
    double number(dynamic value) =>
        value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
    int integer(dynamic value) =>
        value is num ? value.toInt() : int.tryParse('$value') ?? 0;
    return ExchangeOffer(
      id: '${json['id'] ?? ''}',
      exists: json['exists'] != false,
      partner: '${json['partner'] ?? ''}',
      fromAmount: number(json['fromAmount']),
      toAmount: number(json['toAmount']),
      fixed: json['fixed'] == true,
      min: number(json['min']),
      max: number(json['max']),
      duration: '${json['duration'] ?? ''}',
      supportRate: integer(json['supportRate']),
      direction: '${json['direction'] ?? 'direct'}',
      routingType: '${json['routingType'] ?? ''}',
    );
  }

  final String id;
  final String partner;
  final double fromAmount;
  final double toAmount;
  final bool fixed;
  final double min;
  final double max;
  final String duration;
  final int supportRate;
  final String direction;
  final String routingType;

  /// False when the partner currently has no offer for this pair.
  final bool exists;

  /// Whether [amount] is inside this offer's limits. A limit of 0 means none.
  bool accepts(double amount) =>
      (min <= 0 || amount >= min) && (max <= 0 || amount <= max);

  /// Whether an exchange can be created from this offer.
  bool get available => exists && toAmount > 0 && accepts(fromAmount);
}
