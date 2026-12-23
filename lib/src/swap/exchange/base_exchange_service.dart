import 'package:beldex_wallet/src/swap/exchange/models/coin_info.dart';
import 'package:beldex_wallet/src/swap/exchange/models/exchange_rate.dart';
import 'package:beldex_wallet/src/swap/exchange/models/exchange_offer.dart';
import 'package:beldex_wallet/src/swap/exchange/models/order_info.dart';
import 'package:beldex_wallet/src/swap/exchange/models/order_request.dart';
import 'package:beldex_wallet/src/swap/exchange/models/pair_params.dart';
import 'package:beldex_wallet/src/swap/model/validate_address_model.dart';

abstract class BaseExchangeService {
  String get exchangeName;
  String get exchangeUrl;

  Future<List<CoinInfo>> getCurrencies();

  Future<PairParams?> getPairParams({
      required String fromCurrency,
      required String fromNetwork,
      required String toCurrency,
      required String toNetwork,
      required String amount
  });

  Future<ExchangeRate?> getExchangeRate({
    required String fromCurrency,
    required String fromNetwork,
    required String toCurrency,
    required String toNetwork,
    required String amount
  });

  Future<List<ExchangeOffer>> getOffers({
    required String fromCurrency,
    required String fromNetwork,
    required String toCurrency,
    required String toNetwork,
    required String amount,
    bool forceRefresh = false,
  }) async => [];

  Future<ValidateAddressResult?> validateAddress({
    required String currency,
    required String network,
    required String address,
    String? memo,
  });

  Future<OrderInfo?> createOrder(OrderRequest request);

  Future<OrderInfo?> getOrderInfo(String orderId, String? destinationAddress);
}
