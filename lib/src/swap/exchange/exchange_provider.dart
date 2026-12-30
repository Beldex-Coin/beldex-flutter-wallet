enum ExchangeProviderType {
  changelly,
  quickex,
  swapspace,
}

extension ExchangeProviderTypeExtension on ExchangeProviderType {
  String get displayName {
    switch (this) {
      case ExchangeProviderType.swapspace:
        return 'swapspace';
      case ExchangeProviderType.changelly:
        return 'changelly';
      case ExchangeProviderType.quickex:
        return 'quickex';
    }
  }

  String get logoAsset {
    switch (this) {
      case ExchangeProviderType.swapspace:
        return 'assets/images/swap/swap.svg';
      case ExchangeProviderType.changelly:
        return 'assets/images/swap/swap.svg';
      case ExchangeProviderType.quickex:
        return 'assets/images/swap/swap_icon.svg';
    }
  }
}
