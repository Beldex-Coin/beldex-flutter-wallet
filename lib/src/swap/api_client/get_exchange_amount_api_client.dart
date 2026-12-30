import 'package:beldex_wallet/src/swap/exchange/exchange_manager.dart';
import 'package:beldex_wallet/src/swap/exchange/models/exchange_rate.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_exchange_service.dart';

class GetExchangeAmountApiClient {
  ExchangeRate? data;

  Future<ExchangeRate?> getExchangeAmountData(context, Map<String, String> params) async {
    final service = ExchangeManager.selectedService;
    if (service == null) {
      return null;
    }
    if (service is SwapspaceExchangeService) {
      // Quote the offer the user picked, not just the best one.
      return data = await service.getRateForOffer(
        fromCurrency: params['from'] ?? '',
        fromNetwork: params['fromNetwork'] ?? '',
        toCurrency: params['to'] ?? '',
        toNetwork: params['toNetwork'] ?? '',
        amount: params['amountFrom'] ?? params['amount'] ?? '0',
        partner: params['partner'],
        fixed: params['fixed'] == null ? null : params['fixed'] == 'true',
        quick: params['quick'] == 'true',
      );
    }
    data = await service.getExchangeRate(
      fromCurrency: params['from'] ?? '',
      fromNetwork: params['fromNetwork'] ?? '',
      toCurrency: params['to'] ?? '',
      toNetwork: params['toNetwork'] ?? '',
      amount: params['amountFrom'] ?? params['amount'] ?? '0',
    );
    return data;
  }
}
